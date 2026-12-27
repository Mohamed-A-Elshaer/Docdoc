import { createClient } from "@supabase/supabase-js";

type Env = (key: string) => string | undefined;

function failure(error: string, status = 409, retryCheckout = false) {
  return Response.json({ error, retry_checkout: retryCheckout }, { status });
}

// Browser returns are only navigation hints. They cannot capture or book.
function browserReturn(url: URL) {
  const result = url.searchParams.get("result");
  const token = url.searchParams.get("token") ?? "";
  if (
    !["approved", "cancelled"].includes(result ?? "") ||
    !/^[A-Z0-9]{1,36}$/.test(token)
  ) {
    return new Response("Return to Docdoc to check your payment or cancel.", {
      status: 400,
    });
  }
  return new Response(null, {
    status: 302,
    headers: {
      Location: `com.example.docdoc://paypal-callback/${result}?token=${token}`,
      "Cache-Control": "no-store",
    },
  });
}

async function paypalClient(env: Env) {
  const id = env("PAYPAL_CLIENT_ID");
  const secret = env("PAYPAL_CLIENT_SECRET");
  const mode = env("PAYPAL_ENV") ?? "sandbox";
  if (!id || !secret || !["live", "sandbox"].includes(mode)) return null;
  const base = mode === "live"
    ? "https://api-m.paypal.com"
    : "https://api-m.sandbox.paypal.com";
  const auth = await fetch(base + "/v1/oauth2/token", {
    method: "POST",
    headers: { Authorization: "Basic " + btoa(id + ":" + secret) },
    body: new URLSearchParams({ grant_type: "client_credentials" }),
  });
  if (!auth.ok) return null;
  const { access_token } = await auth.json();
  if (!access_token) return null;
  return async (path: string, requestId?: string, body: object = {}) => {
    const response = await fetch(base + path, {
      method: requestId ? "POST" : "GET",
      headers: {
        Authorization: "Bearer " + access_token,
        "Content-Type": "application/json",
        Prefer: "return=representation",
        ...(requestId ? { "PayPal-Request-Id": requestId } : {}),
      },
      body: requestId ? JSON.stringify(body) : undefined,
    });
    if (!response.ok) throw new Error("PayPal request failed");
    return await response.json();
  };
}

export async function handleBooking(request: Request, env: Env) {
  if (request.method === "GET") return browserReturn(new URL(request.url));
  if (request.method !== "POST") return failure("Method not allowed", 405);
  const authorization = request.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) {
    return failure("Sign in required", 401);
  }
  try {
    const url = env("SUPABASE_URL")!;
    const userClient = createClient(url, env("SUPABASE_ANON_KEY")!, {
      global: { headers: { Authorization: authorization } },
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: { user } } = await userClient.auth.getUser(
      authorization.slice(7),
    );
    if (!user) return failure("Sign in required", 401);

    const body = await request.json();
    const starting = body.action === "start" &&
      Number.isInteger(body.doctor_id) &&
      typeof body.start === "string" &&
      /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:00$/.test(body.start);
    const confirming = body.action === "confirm" &&
      typeof body.order_id === "string" &&
      /^[A-Z0-9]{1,36}$/.test(body.order_id);
    if (!starting && !confirming) {
      return failure("Invalid checkout request", 400);
    }
    const paypal = await paypalClient(env);
    if (!paypal) return failure("PayPal checkout is not configured.", 503);

    const orders = "/v2/checkout/orders";
    if (starting) {
      const { data: hold, error } = await userClient.rpc("reserve_booking", {
        p_doctor_id: body.doctor_id,
        p_start: body.start,
      });
      if (error) return failure(error.message);
      const callback = url + "/functions/v1/booking-paypal?result=";
      const order = await paypal(orders, hold.reservation_id, {
        intent: "CAPTURE",
        purchase_units: [{
          custom_id: [user.id, hold.reservation_id, Date.parse(hold.expires_at)]
            .join(":"),
          description: "Docdoc appointment",
          amount: {
            currency_code: hold.currency.toUpperCase(),
            value: (hold.amount_minor / 100).toFixed(2),
          },
        }],
        payment_source: {
          paypal: {
            experience_context: {
              shipping_preference: "NO_SHIPPING",
              user_action: "PAY_NOW",
              return_url: callback + "approved",
              cancel_url: callback + "cancelled",
            },
          },
        },
      });
      const approved = ["APPROVED", "COMPLETED"].includes(order.status);
      const approvalUrl = order.links?.find((link: { rel: string }) =>
        ["payer-action", "approve"].includes(link.rel)
      )?.href;
      if (!order.id || (!approved && !approvalUrl)) {
        return failure("Could not open PayPal.", 502);
      }
      return Response.json({
        order_id: order.id,
        approved,
        approval_url: approvalUrl,
      });
    }

    const path = orders + "/" + body.order_id;
    let order = await paypal(path);
    const unit = order.purchase_units?.[0];
    const [patient, reservation, expires] = (unit?.custom_id ?? "").split(":");
    if (
      patient !== user.id || !reservation ||
      !Number.isFinite(Number(expires)) ||
      order.id !== body.order_id || order.intent !== "CAPTURE" ||
      order.purchase_units.length !== 1
    ) {
      return failure("This order does not belong to this patient.", 403);
    }
    if (order.status === "APPROVED") {
      if (Number(expires) <= Date.now()) {
        return failure(
          "The reservation expired. Please book again.",
          409,
          true,
        );
      }
      order = await paypal(path + "/capture", "capture-" + body.order_id);
    }
    if (order.status !== "COMPLETED") {
      return failure("PayPal approval is required before booking.", 409, true);
    }
    const captures = order.purchase_units?.[0]?.payments?.captures;
    const capture = captures?.[0];
    if (capture?.status === "REFUNDED") {
      return failure("PayPal refunded this payment.", 409, true);
    }
    if (
      order.id !== body.order_id || captures?.length !== 1 ||
      capture?.status !== "COMPLETED" ||
      !capture.id || capture.amount.currency_code !== "USD" ||
      unit.amount.currency_code !== "USD" ||
      capture.amount.value !== unit.amount.value
    ) {
      return failure(
        "PayPal has not verified the full payment. Check its status before paying again.",
      );
    }

    const admin = createClient(url, env("SUPABASE_SERVICE_ROLE_KEY")!, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: appointmentId, error } = await admin.rpc(
      "confirm_paid_booking",
      {
        p_reservation_id: reservation,
        p_payment_reference: "paypal:" + capture.id,
        p_amount_minor: Math.round(Number(capture.amount.value) * 100),
        p_currency: "usd",
      },
    );
    if (error) {
      // Only refund a definitive rejection. A transient failure could hide a committed booking.
      if (
        error.code === "PBR01" ||
        [
          "Reservation already paid",
          "This appointment slot is already booked",
          "Payment details do not match reservation",
        ].includes(error.message)
      ) {
        try {
          const refund = await paypal(
            `/v2/payments/captures/${capture.id}/refund`,
            "refund-" + capture.id,
          );
          if (["COMPLETED", "PENDING"].includes(refund.status)) {
            return failure(
              "This reservation is unavailable. PayPal accepted the refund.",
              409,
              true,
            );
          }
        } catch {
          // The refund outcome is uncertain. Preserve the order for a safe retry.
        }
        return failure(
          "Your refund could not be verified. Contact support before paying again.",
          502,
        );
      }
      return failure("Payment received. Retry to verify this booking.", 502);
    }
    const { data: appointment, error: readError } = await userClient.from(
      "appointments",
    )
      .select("id, start_time, end_time, status, notes, appoint_price")
      .eq("id", appointmentId).eq("user_uid", user.id).single();
    if (readError) {
      return failure("Retry to load your confirmed appointment.", 502);
    }
    return Response.json(appointment);
  } catch {
    return failure("PayPal checkout could not be verified. Please retry.", 502);
  }
}
