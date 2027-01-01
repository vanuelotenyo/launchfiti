# LaunchFiti

Kenya's software marketplace. Next.js 16, Supabase (database, login, pictures), Resend (email), Docker for HCode.

## Run it
```bash
npm ci
npm run dev      # http://localhost:3000
npm test         # link safety and badge checks
```
Database workflow tests: `supabase/tests/workflows.sql`. Run them only on a throwaway database.

## Database
Run the files in `supabase/migrations` in order, once, on an empty project. They create 28 tables with row level security, the workflows, 55 main categories and about 500 subcategories, and 7 real listings that owners can claim.

## Go live
0. Run `supabase/finish-database.sql` once in the Supabase SQL editor. The site shows errors until this is done.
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

## Not built yet
- Adverts with reports, selling software licences through the site
- Revenue checks through Paystack, M-Pesa, Stripe and others (staff can review evidence by hand)
- Writing and sending the weekly newsletter, blog, company pages, community forum, follow buttons
- Waitlists, referrals, LaunchFiti Boost, auctions, two-step login, social login
- Automatic website screenshots (needs a paid service; the form uses the site's own sharing picture or an upload)
- Automatic badge rechecks (owners can check any time)
- The other free tools, such as M-Pesa fees, SEO and uptime checks
