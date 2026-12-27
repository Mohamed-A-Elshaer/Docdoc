import { handleBooking } from "./handler.ts";

if (
  !Deno.env.get("PAYPAL_CLIENT_ID") || !Deno.env.get("PAYPAL_CLIENT_SECRET")
) {
  console.error("booking-paypal missing merchant credentials");
} else {
  console.info("booking-paypal merchant credentials present");
}

Deno.serve((request) => handleBooking(request, (name) => Deno.env.get(name)));
