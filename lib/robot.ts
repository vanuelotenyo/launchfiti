import 'server-only'
import { createHash, createHmac, randomBytes, randomUUID, timingSafeEqual } from 'node:crypto'; import { s } from './act'
// The "I am not a robot" box. The browser solves a small sum before a form can be sent. Each answer works once. A computer that asks for many gets harder sums.
const K=process.env.SUPABASE_SECRET_KEY||randomBytes(32).toString('hex'),sign=(t:string)=>createHmac('sha256',K).update('robot:'+t).digest('hex').slice(0,32),used=new Map<string,number>(),asked=new Map<string,number[]>()
const BASE=15,TOP=20
export function ticket(ip:string){const now=Date.now(),l=(asked.get(ip)||[]).filter(t=>now-t<6e5);l.push(now);if(asked.size>20000)asked.clear();asked.set(ip,l.slice(-200));const b=Math.min(TOP,BASE+Math.floor(l.length/12)),t=`${now}.${randomUUID()}.${b}`;return {t:t+'.'+sign(t),b}}
export const human=(v:string)=>{if(v.length>160)return false;const [at,id,bits,sg,n]=v.split('.');if(!at||!id||!bits||!sg||!n)return false;const a=Buffer.from(sg),b=Buffer.from(sign(`${at}.${id}.${bits}`)),age=Date.now()-Number(at);if(a.length!==b.length||!timingSafeEqual(a,b)||!(age>1200&&age<4*36e5))return false
  if(createHash('sha256').update(v).digest().readUInt32BE(0)>>>(32-Number(bits))!==0||used.has(id))return false;if(used.size>50000)for(const [k,t] of used)if(Date.now()-t>4*36e5)used.delete(k);used.set(id,Date.now());return true}
export const ROBOT={error:'Please tick "I am not a robot" and try again.'}
// True when a form came from a robot: the hidden box was filled, or the sum is missing, wrong or already used
export const robot=(f:FormData)=>!!s(f,'website_2')||!human(s(f,'sum',200))
