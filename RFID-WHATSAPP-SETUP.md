# RFID and admission WhatsApp setup

## 1. Apply the database migration
In Supabase Dashboard → SQL Editor, run the complete file:
`supabase/rfid-whatsapp-migration.sql`

This adds a unique RFID UID per student, the RFID attendance table, and a database function that permits only one IN and one OUT per student per India-local date. It blocks later scans even if the same card is scanned from another browser/device.

## 2. Use RFID attendance
1. Sign in to the Academy Portal using an administrator account.
2. Open the new **RFID Attendance** panel, then **Open RFID Attendance**.
3. In **Link RFID card to student**, choose the student's FSA code, scan the card UID into the UID box, and save.
4. Scan cards in the attendance box. First scan records IN, second records OUT, and all later scans that day are rejected.
The RFID page is administrator-only. Students can be identified by their existing student code or their linked card UID.

## 3. Enable automatic WhatsApp admission confirmations
The admission form now stores the guardian's WhatsApp consent. It only attempts a message when the guardian contact number is present and the consent checkbox is selected.

Automatic delivery needs a Meta WhatsApp Cloud API account, an approved WhatsApp message template with two body variables (student name and student code), and the following Supabase Edge Function secrets:
- `WHATSAPP_TOKEN`
- `WHATSAPP_PHONE_NUMBER_ID`
- `WHATSAPP_TEMPLATE_NAME`
- `WHATSAPP_LANGUAGE_CODE` (for example `en`)

Deploy `supabase/functions/send-admission-whatsapp/index.ts` as the Supabase Edge Function named `send-admission-whatsapp`. Keep the token in Supabase secrets only; never put it in frontend code or GitHub. The function checks the caller is an administrator and verifies saved consent before sending.

Until the SQL migration, Edge Function deployment, and Meta template/secrets are configured, the admission itself will still save, but WhatsApp sending will report that setup is pending. Netlify publishing is a separate step and may remain paused by the team's credit restriction.
