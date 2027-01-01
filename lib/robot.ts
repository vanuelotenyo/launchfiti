import 'server-only'
import { createHash, createHmac, randomBytes, randomUUID, timingSafeEqual } from 'node:crypto'; import { ip, s } from './act'
// Our own "I am not a robot" box. It is used only when Turnstile is not set up. The browser solves a small sum before a form can be sent. Each answer works once. A computer that asks for many gets harder sums.
const K=process.env.SUPABASE_SECRET_KEY||randomBytes(32).toString('hex'),sign=(t:string)=>createHmac('sha256',K).update('robot:'+t).digest('hex').slice(0,32),used=new Map<string,number>(),asked=new Map<string,number[]>()
const BASE=15,TOP=20
export function ticket(ip:string){const now=Date.now(),l=(asked.get(ip)||[]).filter(t=>now-t<6e5);l.push(now);if(asked.size>20000)asked.clear();asked.set(ip,l.slice(-200));const b=Math.min(TOP,BASE+Math.floor(l.length/12)),t=`${now}.${randomUUID()}.${b}`;return {t:t+'.'+sign(t),b}}
export const human=(v:string)=>{if(v.length>160)return false;const [at,id,bits,sg,n]=v.split('.');if(!at||!id||!bits||!sg||!n)return false;const a=Buffer.from(sg),b=Buffer.from(sign(`${at}.${id}.${bits}`)),age=Date.now()-Number(at);if(a.length!==b.length||!timingSafeEqual(a,b)||!(age>1200&&age<4*36e5))return false
  if(createHash('sha256').update(v).digest().readUInt32BE(0)>>>(32-Number(bits))!==0||used.has(id))return false;if(used.size>50000)for(const [k,t] of used)if(Date.now()-t>4*36e5)used.delete(k);used.set(id,Date.now());return true}
export const ROBOT={error:'Please finish the "I am not a robot" check and try again.'}
// Cloudflare Turnstile. The site key is public. The secret key lives only in HCode as TURNSTILE_SECRET, and Turnstile is on when it is there.
export const TOKEN='cf-turnstile-response'
export const turnstileKey=()=>process.env.TURNSTILE_SECRET?process.env.TURNSTILE_SITE_KEY||'0x4AAAAAAHMxX0Bw3VOUqVJW':undefined
const hosts=()=>(process.env.TURNSTILE_HOSTNAMES||new URL(process.env.SITE_URL||'https://www.launchfiti.co.ke').hostname).split(',').map(h=>h.trim()).filter(Boolean)
const VERIFY=/^http:\/\/localhost:\d+$/.test(process.env.TURNSTILE_API_URL||'')?process.env.TURNSTILE_API_URL!:'https://challenges.cloudflare.com'
// Any doubt means no: a missing answer, a used one, the wrong form, the wrong website, or no reply from Cloudflare
async function passed(token:string,act:string){if(!token||token.length>2048)return false;try{const from=await ip(),r=await fetch(VERIFY+'/turnstile/v0/siteverify',{method:'POST',cache:'no-store',signal:AbortSignal.timeout(10000),body:new URLSearchParams({secret:process.env.TURNSTILE_SECRET!,response:token,...(from?{remoteip:from}:{})})});if(!r.ok)throw new Error('siteverify '+r.status);const j=await r.json(),ok=j.success===true&&j.action===act&&hosts().includes(j.hostname);if(!ok)console.error('Turnstile said no:',act,j.hostname||'',j.action||'',(j['error-codes']||[]).join(' '));return ok}catch(e:any){console.error('Turnstile:',e.message);return false}}
// True when a form came from a robot: the hidden box was filled, or the check was not passed
export const robot=async(f:FormData,act:string)=>!!s(f,'website_2')||!(process.env.TURNSTILE_SECRET?await passed(s(f,TOKEN,2100),act):human(s(f,'sum',200)))
