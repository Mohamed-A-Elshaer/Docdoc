# PayPal appointment checkout

The Flutter booking screen calls `booking-paypal` with the patient's Supabase
session. The function reserves a slot and calculates the USD amount through the
existing `reserve_booking` RPC. The browser opens PayPal for approval. Only an
authenticated POST can capture payment and call `confirm_paid_booking`. The
public GET redirects back to Docdoc and never modifies a booking.

## Configure the sandbox

1. Use the same Supabase project as the app, with the existing booking
   migrations installed. No additional database migration is needed.
2. Create a PayPal sandbox REST app. Rotate any credentials included in previous
   Flutter builds. Keep the following settings in Supabase Edge Function
   secrets. For CLI setup, use the ignored local file
   `supabase/functions/.env.paypal.development.local` with these variable names.

   ```dotenv
   PAYPAL_ENV=sandbox
   PAYPAL_CLIENT_ID=
   PAYPAL_CLIENT_SECRET=
   ```

3. From the project root, use an authenticated Supabase CLI and the project's
   reference. The CLI reads the browser callback setting from
   `supabase/config.toml`.

   ```sh
   supabase secrets set --env-file supabase/functions/.env.paypal.development.local --project-ref YOUR_PROJECT_REF
   supabase functions deploy booking-paypal --use-api --project-ref YOUR_PROJECT_REF
   ```

   The function defaults to sandbox mode. Only an explicit `PAYPAL_ENV=live`
   with matching live credentials enables real payments. The Flutter build mode
   does not select the payment environment.

4. Rebuild the Android or iOS app so the callback registration takes effect.
   Choose a future appointment, select PayPal, and approve with a separate
   sandbox buyer account. If the browser stays open, switch to Docdoc and tap
   **Verify payment**. Check that the appointment appears once under
   **Upcoming**. Repeat with cancellation and confirm that no appointment is
   created. A cancelled checkout keeps the existing hold until it expires.

## Recovery and tests

Retry an interrupted confirmation from the same booking screen. The server
rechecks the order and uses the capture ID as the booking payment reference. If
a hold expires during capture, the function requests a refund. The app keeps the
retry ID in memory. There is no background reconciliation after the app is
terminated. Check PayPal and Supabase before retrying an uncertain charge after
a restart.

Run `flutter test --no-pub test/paypal_checkout_test.dart` from the repository
root. Run `deno test handler_test.ts` from this directory for mocked backend
tests.
