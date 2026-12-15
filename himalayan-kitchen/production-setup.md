# Himalayan Kitchen production setup
This is an unapproved development project. Do not accept real orders or payments yet.
1. Obtain owner consent, verified menu, prices, hours, address, phone, WhatsApp, logo, photos, social links and policies.
2. Create Supabase project; review and test production.sql before running. Enable email authentication. Create owner and manager accounts and assign staff roles through SQL editor. Never publish service role credentials.
3. Configure frontend with project URL and publishable key. Test RLS, customer isolation, staff permissions, reservation conflicts, rate limits and order totals before launch.
4. Payments require merchant onboarding and server-side payment creation and signed webhook verification. Do not trust browser payment status.
5. Domain purchase and DNS require owner approval. Remove noindex only after approval. Add verified metadata and sitemap.
Current SQL is a development foundation, not audited production infrastructure. Staff dashboard, checkout, payment integration and deployment still pending.
