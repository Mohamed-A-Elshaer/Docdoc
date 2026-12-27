import { strict as assert } from "node:assert";
import { handleBooking } from "./handler.ts";

const url = "https://example.supabase.co/functions/v1/booking-paypal";
const env = (key: string) =>
  key === "SUPABASE_URL"
    ? "https://example.supabase.co"
    : key === "PAYPAL_ENV"
    ? "sandbox"
    : "test-only";
const confirm = { action: "confirm", order_id: "ORDER1" };
const money = { currency_code: "USD", value: "375.00" };
const expires = Date.now() + 600000;
const unit = { custom_id: "patient:hold:" + expires, amount: money };
const approved = {
  id: "ORDER1",
  intent: "CAPTURE",
  status: "APPROVED",
  purchase_units: [unit],
};
const capture = { id: "CAP1", status: "COMPLETED", amount: money };
const completed = {
  ...approved,
  status: "COMPLETED",
  purchase_units: [
    { ...unit, payments: { captures: [capture] } },
  ],
};

type Call = { path: string; headers: Headers; body: string };
async function simulate(body: object, responses: unknown[]) {
  const original = globalThis.fetch;
  const calls: Call[] = [];
  const queue = [{ id: "patient" }, { access_token: "token" }, ...responses];
  globalThis.fetch = async (input, init) => {
    const req = new Request(input, init);
    const path = new URL(req.url).pathname;
    calls.push({ path, headers: req.headers, body: await req.text() });
    const next = queue.shift();
    return next instanceof Response ? next : Response.json(next);
  };
  try {
    const response = await handleBooking(
      new Request(url, {
        method: "POST",
        headers: { Authorization: "Bearer test" },
        body: JSON.stringify(body),
      }),
      env,
    );
    return { response, calls: calls.slice(2) };
  } finally {
    globalThis.fetch = original;
  }
}

Deno.test("only navigation is public", async () => {
  const link = await handleBooking(
    new Request(url + "?result=approved&token=ORDER1"),
    env,
  );
  assert.equal(
    link.headers.get("Location"),
    "com.example.docdoc://paypal-callback/approved?token=ORDER1",
  );
  const response = await handleBooking(
    new Request(url, { method: "POST" }),
    env,
  );
  assert.equal(response.status, 401);
});

Deno.test("start ignores client price and uses the server hold and its idempotency key", async () => {
  const start = {
    action: "start",
    doctor_id: 4,
    start: "2026-12-27T15:30:00",
    amount: 1,
  };
  const { response, calls } = await simulate(start, [
    {
      reservation_id: "hold",
      expires_at: new Date(expires).toISOString(),
      amount_minor: 37500,
      currency: "usd",
    },
    {
      id: "ORDER1",
      status: "PAYER_ACTION_REQUIRED",
      links: [{
        rel: "payer-action",
        href: "https://www.sandbox.paypal.com/checkoutnow?token=ORDER1",
      }],
    },
  ]);
  assert.equal(response.status, 200);
  assert.equal(calls[0].path, "/rest/v1/rpc/reserve_booking");
  assert.deepEqual(JSON.parse(calls[0].body), {
    p_doctor_id: 4,
    p_start: start.start,
  });
  assert.equal(calls[1].path, "/v2/checkout/orders");
  assert.equal(calls[1].headers.get("PayPal-Request-Id"), "hold");
  assert.deepEqual(JSON.parse(calls[1].body).purchase_units[0].amount, money);
});

Deno.test("reject another patient, expired hold and missing approval before capture", async () => {
  for (
    const order of [
      {
        ...approved,
        purchase_units: [{ ...unit, custom_id: "someone:hold:" + expires }],
      },
      {
        ...approved,
        purchase_units: [{ ...unit, custom_id: "patient:hold:1" }],
      },
      { ...approved, status: "PAYER_ACTION_REQUIRED" },
    ]
  ) {
    const { response, calls } = await simulate(confirm, [order]);
    assert.ok([403, 409].includes(response.status));
    assert.equal(calls.length, 1);
  }
});

Deno.test("only verified full captures can confirm, and a retry skips capture", async () => {
  for (const orders of [[approved, completed], [completed]]) {
    const { response, calls } = await simulate(confirm, [...orders, 17, {
      id: 17,
    }]);
    assert.equal(response.status, 200);
    assert.equal(calls.length, orders.length + 2);
    if (orders.length === 2) {
      assert.equal(calls[1].path, "/v2/checkout/orders/ORDER1/capture");
    }
    const rpc = calls[orders.length];
    assert.equal(rpc.path, "/rest/v1/rpc/confirm_paid_booking");
    assert.deepEqual(JSON.parse(rpc.body), {
      p_reservation_id: "hold",
      p_payment_reference: "paypal:CAP1",
      p_amount_minor: 37500,
      p_currency: "usd",
    });
    assert.deepEqual(await response.json(), { id: 17 });
  }
});

Deno.test("pending or mismatched captures cannot book", async () => {
  for (
    const invalid of [{ ...capture, status: "PENDING" }, {
      ...capture,
      amount: { ...money, value: "1.00" },
    }, { ...capture, amount: { ...money, currency_code: "EUR" } }]
  ) {
    const { response, calls } = await simulate(confirm, [approved, {
      ...completed,
      purchase_units: [{ ...unit, payments: { captures: [invalid] } }],
    }]);
    assert.equal(response.status, 409);
    assert.equal(calls.length, 2);
  }
});

Deno.test("expiry after capture refunds, ambiguous database errors never refund", async () => {
  for (const code of ["PBR01", "timeout"]) {
    const { response, calls } = await simulate(confirm, [
      completed,
      Response.json({ code, message: "Failed" }, { status: 400 }),
      { status: "COMPLETED" },
    ]);
    if (code === "PBR01") {
      assert.equal(calls[2].path, "/v2/payments/captures/CAP1/refund");
      assert.equal(calls[2].headers.get("PayPal-Request-Id"), "refund-CAP1");
      assert.equal((await response.json()).retry_checkout, true);
    } else {
      assert.equal(response.status, 502);
      assert.equal(calls.length, 2);
    }
  }
});
