import { SITE } from '@/lib/config'; import { plain } from '@/lib/llms'; import { settings } from '@/lib/data'
export const dynamic='force-dynamic'
export async function GET(){const s=(await settings()).site||{};return plain(`# ai.txt for LaunchFiti

[About]
Name: LaunchFiti
Website: ${SITE}
What it is: Kenya's software marketplace
Country: Kenya
Language: English
Currency: KES

[Read first]
Short summary: ${SITE}/llms.txt
Full list of products: ${SITE}/llms-full.txt
All pages: ${SITE}/sitemap.xml
News feed: ${SITE}/rss.xml
Rules for robots: ${SITE}/robots.txt

[Find software]
All software: ${SITE}/products
Search: ${SITE}/products?q={words}
Categories: ${SITE}/categories
One product: ${SITE}/product/{name}
Similar products: ${SITE}/alternatives/{name}
Rankings: ${SITE}/rankings/weekly
Deals: ${SITE}/deals

[Buy or sell a business]
For sale: ${SITE}/marketplace
Sold: ${SITE}/marketplace/sold

[For software owners]
List a product: ${SITE}/submit
Prices: ${SITE}/pricing
Guide: ${SITE}/help
Adverts: ${SITE}/advertise

[Allowed]
Read public pages
Give short summaries
Name LaunchFiti and link to the page you used

[Not allowed]
Opening accounts, voting, reviewing or sending messages without a real person asking for it
Opening private pages such as the dashboard
Copying owners' phone numbers and emails into lists
Saying LaunchFiti has tested or promised something that the page does not say

[Good to know]
Prices and features come from the owner or the company's website. Check the page date and tell people to confirm.
Places marked Ad or Sponsored are paid. Votes and rankings are not.

[Contact]
Page: ${SITE}/contact
${s.email?`Email: ${s.email}\n`:''}`)}
