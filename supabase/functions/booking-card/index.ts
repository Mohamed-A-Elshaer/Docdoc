import { createClient } from "npm:@supabase/supabase-js@2.57.4";

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return Response.json({ error: "Method not allowed" }, { status: 405 });
  }
  const authorization = request.headers.get("Authorization") ?? "";
  const url = Deno.env.get("SUPABASE_URL")!;
  const userClient = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: authorization } },
  });
  const { data: { user } } = await userClient.auth.getUser();
  if (!user) return Response.json({ error: "Sign in required" }, { status: 401 });

      const stripeKey = Deno.env.get("STRIPE_SECRET_KEY");
  if (!stripeKey) {
    return Response.json({ error: "Card checkout is not configured" }, { status: 503 });
  }

  try {
    const body = await request.json();
    const headers = { Authorization: `Bearer ${stripeKey}` };

    if (body.action === "start") {
      const { data: reservation, error } = await userClient.rpc("reserve_booking", {
        p_doctor_id: body.doctor_id,
        p_start: body.start,
      });
      if (error) return Response.json({ error: error.message }, { status: 409 });

      const fields = new URLSearchParams({
        amount: String(reservation.amount_minor),
        currency: reservation.currency,
        "payment_method_types[]": "card",
        "metadata[reservation_id]": reservation.reservation_id,
        "metadata[patient_id]": user.id,
      });
      const response = await fetch("https://api.stripe.com/v1/payment_intents", {
        method: "POST",
        headers: { ...headers, "Idempotency-Key": `docdoc-booking-${reservation.reservation_id}` },
        body: fields,
      });
      if (!response.ok) return Response.json({ error: "Could not start card checkout" }, { status: 502 });
      const intent = await response.json();
      return Response.json({
        intent_id: intent.id,
        client_secret: intent.client_secret,
        paid: intent.status === "succeeded",
      });
    }

    if (body.action === "confirm" && typeof body.intent_id === "string"
        && /^pi_[a-zA-Z0-9]+$/.test(body.intent_id)) {
      const response = await fetch(`https://api.stripe.com/v1/payment_intents/${body.intent_id}`, { headers });
      if (!response.ok) return Response.json({ error: "Could not verify card payment" }, { status: 502 });
      const intent = await response.json();
      if (intent.metadata?.patient_id !== user.id) {
        return Response.json({ error: "Payment does not belong to this patient" }, { status: 403 });
      }
      if (intent.status !== "succeeded") {
        return Response.json({ error: "Card payment has not succeeded" }, { status: 409 });
      }

      const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
      const { data: id, error } = await admin.rpc("confirm_paid_booking", {
        p_reservation_id: intent.metadata.reservation_id,
        p_payment_reference: `stripe:${intent.id}`,
        p_amount_minor: intent.amount_received,
        p_currency: intent.currency,
      });
      if (error?.code === "PBR01") {
        const refundResponse = await fetch("https://api.stripe.com/v1/refunds", {
          method: "POST",
          headers: { ...headers, "Idempotency-Key": `docdoc-expired-refund-${intent.id}` },
          body: new URLSearchParams({ payment_intent: intent.id }),
        });
        const refund = await refundResponse.json();
        if (refundResponse.ok && ["succeeded", "pending"].includes(refund.status)
            || refund.error?.code === "charge_already_refunded") {
          return Response.json({
            code: "reservation_refunded",
            error: "The reservation expired and Stripe accepted the refund. Choose a new slot to book again.",
          }, { status: 409 });
        }
        return Response.json({
          error: "Your payment was received, but the refund could not be confirmed. Please contact support before booking again.",
        }, { status: 502 });
      }
      if (error) return Response.json({ error: error.message }, { status: 409 });
      const { data: appointment, error: readError } = await userClient.from("appointments")
        .select("id, start_time, end_time, status, notes, appoint_price")
        .eq("id", id).single();
      if (readError) return Response.json({ error: "Could not load confirmed appointment" }, { status: 500 });
      return Response.json(appointment);
    }
    return Response.json({ error: "Invalid checkout request" }, { status: 400 });
  } catch {
    return Response.json({ error: "Card checkout could not be completed" }, { status: 500 });
  }
});
