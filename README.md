# LaunchFiti

Kenya's software marketplace. Next.js 16, Supabase (database, login, pictures), Resend (email), Docker for HCode.

## Run it
```bash
npm ci
npm run dev      # http://localhost:3000
npm test         # link safety, badge checks, and safe text from the editor
```
Database workflow tests: `supabase/tests/workflows.sql`. Run them only on a throwaway database.

## Database
Run the files in `supabase/migrations` in order, once, on an empty project. They create the tables with row level security, the workflows, 55 main categories and about 500 subcategories, and 7 real listings that owners can claim.

## Go live
0. Run `supabase/finish-database.sql` once (after `001_schema.sql`, which is already in the live project) in the Supabase SQL editor. The site shows errors until this is done.
1. In HCode, connect this repo (Dockerfile, port 3000).
2. Add the settings from `.env.example`. Type the secret keys yourself.
3. In Supabase > Authentication > URL Configuration, set the Site URL to `https://www.launchfiti.co.ke` and add `https://www.launchfiti.co.ke/auth/callback` to Redirect URLs.
4. In Supabase > Authentication > SMTP, use host `smtp.resend.com`, port 465, user `resend`, your Resend key as the password, and sender `notifications@launchfiti.co.ke`. The built-in sender allows only a few emails an hour.
5. Register on the site, then make yourself super admin in the Supabase SQL editor:
   `insert into user_roles select id,'superadmin' from auth.users where email='YOUR_EMAIL';`
6. In Paystack, set the webhook to `https://www.launchfiti.co.ke/api/paystack`. Start refunds in Paystack; the site updates itself.
7. Add the sitemap `https://www.launchfiti.co.ke/sitemap.xml` in Google Search Console.

Run one copy of the server. Login and form limits are kept in memory.

## Built
Homepage, search with Kiswahili phrases and typo help, filters, categories, product pages, compare, similar products, product form with website reader, review by staff, launch scheduling, votes, saves, reviews, comments, daily to yearly rankings, awards, website badges and checks, share kit, customer messages, business sales with private offers and counteroffers, ownership claims, founder and buyer dashboard, admin, Paystack checkout with receipts, email queue, newsletter sign-up, 6 calculators, sitemaps, RSS, data export and account deletion.

Also: product updates, visitor sources, launch reminders, monthly owner report, marketplace filters, a quiet robot check on forms, deals with member codes, blog and guides, website pages with a writing editor (add, edit, publish or delete many at once), newsletter with drafts, tests, planning and click counts, company pages, waitlists, founder invites, adverts with reports, Boost orders, auctions, revenue checks through Paystack or Stripe, and 15 free tools.

Paystack collects launch fees only. The site never pays anyone and never holds money for buyers or sellers.

## Not built, by choice
- SEO checker, community discussions, follow buttons
- Anything that pays money out

## Not built yet
- Revenue checks through Pesapal, Flutterwave and M-Pesa (staff review statements by hand)
- Automatic website screenshots and a backlink checker (both need a paid data service)
- Two-step login
