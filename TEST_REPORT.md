# Verification

## V2 editorial redesign
- Desktop browser visual review passed: cinematic campaign, new local typefaces, asymmetric catalogue, date concierge, and booking dialog.
- Submitted a test request, confirmed it in the same owner dashboard, checked BOOKED, switched to later dates and confirmed AVAILABLE, tested category filtering, then cancelled the disposable request.
- All ten domain tests and production build pass. The domain logic, data adapter and Supabase migration are unchanged byte-for-byte from V1.
- Responsive styles and reduced-motion support are included; physical mobile device and real QR camera remain unverified.
- New generated campaign photograph: `public/images/campaign.webp`. The five original illustrative inventory products remain unchanged.

## Passed
- Vite production build using React 19.1.1, Vite 6.3.6 and Lucide React 0.542.0.
- Ten automated domain tests covering inclusive date intervals, expiration, pending/cancelled, overdue, double booking, same-day pricing, maintenance, checked-out state and pickup/return.
- Browser walkthrough on desktop Chrome: storefront loads with generated catalogue imagery; create request; owner sees pending reservation; confirm; public card displays Booked; select dates outside confirmed period and see Available; manually look up physical item code; record pickup and return; public card returns to Available.
- Date input event handling was corrected and verified by selecting 6–7 December (Booked) then 8–9 December (Available) for a test reservation.

## Not verified
- Real Supabase connection, database migrations, concurrent multi-device use, and live owner login: no live project credentials were supplied.
- Camera hardware QR decoding: manual code lookup was verified; actual camera access and supported browser must be tested at the client site.
- Mobile physical device QA, payment integration, production abuse prevention.

## Assets
Generated illustrative Indian bridal jewellery photo sheet, cropped into six WebP assets under public/images. Replace the catalogue photos with the client's actual jewellery before launch.
