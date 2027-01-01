import 'server-only'
import { createHash, createHmac, randomBytes, randomUUID, timingSafeEqual } from 'node:crypto'
// A small sum the browser does by itself before a form is sent. People see nothing. A robot that sends thousands of forms must do it thousands of times.
const K=process.env.SUPABASE_SECRET_KEY||randomBytes(32).toString('hex'),sign=(t:string)=>createHmac('sha256',K).update('robot:'+t).digest('hex').slice(0,32),used=new Map<string,number>()
export const BITS=14
export const ticket=()=>{const t=Date.now()+'.'+randomUUID();return t+'.'+sign(t)}
export const human=(v:string)=>{const [at,id,sg,n]=v.split('.');if(!at||!id||!sg||!n||v.length>160)return false;const a=Buffer.from(sg),b=Buffer.from(sign(at+'.'+id)),age=Date.now()-Number(at);if(a.length!==b.length||!timingSafeEqual(a,b)||!(age>1500&&age<4*36e5))return false
  const h=createHash('sha256').update(v).digest();if(h.readUInt16BE(0)>>(16-BITS)!==0)return false;const c=(used.get(id)||0)+1;if(used.size>50000)used.clear();used.set(id,c);return c<=6}
export const ROBOT={error:'Please wait two seconds and press the button again.'}
