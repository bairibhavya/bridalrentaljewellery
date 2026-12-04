# Vaibhavi — Indian Bridal Jewellery Rental

## V2 — Editorial edition
New cinematic bridal campaign, elegant self-hosted serif and sans-serif typography, staggered collection imagery, responsive editorial catalogue, date concierge and refined booking overlay. The existing booking engine, product IDs, demo data keys, owner workflows and Supabase schema are preserved. Fonts are included under `public/fonts` with their license.

White-label React + Vite project inspired by AGS Rental's date-wise booking workflow. All jewellery photos and prices are illustrative demo data, not claims about genuine stock.

## Run locally
1. Install Node.js 20 or newer.
2. Extract the ZIP, open a terminal inside the project folder.
3. Run `npm install`, then `npm run dev`.
4. Open the local URL printed by Vite. Owner portal is linked from the site and available at `/?owner=1`.
5. Run `npm test` and `npm run build` for production output.

Demo mode requires no Supabase account and persists only in the current browser. It is NOT protected authentication or a shared production booking system. Do not enter real customer data.

## Live shared inventory
1. Create a **new** Supabase project. In the SQL Editor, review and run `supabase.sql` once. Never run it on AGS's database.
2. Create the owner's Auth user. Add their UUID to `public.rental_owners` using the SQL Editor.
3. Copy `.env.example` to `.env.local` and set the project URL and public anon/publishable key. Never use a service-role key in Vite.
4. Restart Vite. The owner portal uses Supabase Auth and owner-specific database permissions.
5. Deploy the `dist/` directory to static hosting over HTTPS. Configure the same public environment values at build time.
6. Verify customer request, owner confirmation, overlapping request rejection, date expiry, checkout, overdue and return using two independent browser sessions. Live Supabase was not configured in the development environment. Add server-side abuse protection (CAPTCHA and IP-based throttling) before enabling public bookings.

## Rental workflow
Each catalogue record is a physical piece with a unique permanent code. Selected pickup/return dates are inclusive. Requests are pending until confirmed by the owner. Confirmed reservations block overlapping dates and become available after the booked period if never collected. A picked-up item is blocked until marked returned, even when overdue. The owner can use the scanner tab to scan a physical QR label encoding the exact item code or type it manually; camera access requires HTTPS/localhost and a browser supporting BarcodeDetector. Print labels with a QR encoder using exact item codes.

## White-label customization
- Brand, verified WhatsApp number and location: CONFIG in src/main.jsx. Use international country-code digits without + for WhatsApp. Until configured, the request is recorded only in the dashboard.
- Palette and typography: src/style.css.
- Demonstration inventory: src/domain.js and supabase.sql.
- Replace illustrative photos under public/images; edit item photo URLs from owner inventory. Use real client product photos before launch.
- Each client should use its own Supabase project.

## Current scope
Single-item rental requests, owner confirmation/cancellation, inventory editing and maintenance toggle, QR camera scanning/manual code lookup, pickup and return, date-wise availability, overdue status, search, filters, wishlist, and rental/deposit estimate. No online payment is collected. Multi-item atomic package bookings, automatic QR label printing, uploaded condition-photo records and password reset are future additions.
