import { SITE } from '@/lib/config'; import { plain } from '@/lib/llms'
export const dynamic='force-dynamic'
const NO=['/dashboard','/admin','/api/','/auth/','/magic','/pay/','/r/','/n/','/newsletter/confirm','/newsletter/unsubscribe','/*?*sort=','/*?*price=','/*?*max=','/*?*county=','/*?*rating=','/*?*min=','/*?*profit=','/*?*age=']
// A robot reads only the group with its own name, so each group repeats the private pages.
const G:[string,string[]][]=[['Everyone else',['*']],['Search engines',['Googlebot','Googlebot-Image','Bingbot','DuckDuckBot','Applebot']],['AI assistants that answer questions',['OAI-SearchBot','ChatGPT-User','Claude-User','Claude-SearchBot','PerplexityBot','Perplexity-User']],['AI companies',['GPTBot','ClaudeBot','Google-Extended','Applebot-Extended','CCBot','meta-externalagent']],['Pictures for shared links',['facebookexternalhit','Twitterbot','LinkedInBot','WhatsApp','TelegramBot']]]
export const GET=()=>plain(`# LaunchFiti: ${SITE}\n# AI tools: see ${SITE}/llms.txt and ${SITE}/ai.txt\n\n${G.map(([t,a])=>`# ${t}\n${a.map(x=>'User-agent: '+x).join('\n')}\nAllow: /\n${NO.map(x=>'Disallow: '+x).join('\n')}`).join('\n\n')}\n\nSitemap: ${SITE}/sitemap.xml\n`)
