import 'server-only'
import { headers } from 'next/headers'; import { updateTag } from 'next/cache'
export type R={ok?:string,error?:string}|null
export const s=(f:FormData,k:string,n=3000)=>String(f.get(k)??'').trim().slice(0,n)
// Our own database messages are written for people. Anything else could show how the website is built, so it goes to the log only.
export const msg=(e:any):R=>{const c=String(e.code||''),own=c==='P0001'||!/^([0-9A-Z]{5}|PGRST\d+)$/.test(c);if(/violates check|invalid input|out of range/.test(e.message))return {error:'Please check the details you typed.'};if(/fetch failed/.test(e.message))return {error:'No connection. Please try again.'};if(!own){console.error('Database:',c,e.message);return {error:'Something went wrong. Please try again.'}}return {error:e.message}}
export const hits=new Map<string,number[]>()
export const ip=async()=>((await headers()).get('x-forwarded-for')||'').split(',').pop()!.trim()
export async function limit(key:string,max:number,mins:number){const h=await headers();const ip=(h.get('x-forwarded-for')||'').split(',').pop()!.trim()||'x',k=key+ip,now=Date.now(),l=(hits.get(k)||[]).filter(t=>now-t<mins*60000);if(hits.size>20000)hits.clear();l.push(now);hits.set(k,l);if(l.length>max)throw new Error('Too many tries. Please wait a few minutes.')}
// Counts wrong passwords and email requests for one email address, from any computer
const tries=new Map<string,number[]>(),half=18e5
export const count=(k:string)=>{const now=Date.now();if(tries.size>20000)tries.clear();tries.set(k,[...(tries.get(k)||[]).filter(t=>now-t<half),now])}
export const full=(k:string,max:number)=>{if((tries.get(k)||[]).filter(t=>Date.now()-t<half).length>=max)throw new Error('Too many tries for this email. Please wait 30 minutes.')}
export const fresh=()=>updateTag('public')
export const url=(v:any)=>{const t=String(v||'').trim().slice(0,500);if(!t)return null;const x=/^https?:\/\//i.test(t)?t:'https://'+t;try{return new URL(x).href}catch{throw new Error('This link is not correct: '+t)}}
export const img=(v:any)=>{const t=String(v||'');return t.startsWith(process.env.NEXT_PUBLIC_SUPABASE_URL+'/storage/v1/object/public/media/')||/^\/(listings|blog)\/[\w-]+\.(webp|jpg)$/.test(t)?t:null}
export const list=(v:any,n:number,len=120)=>(Array.isArray(v)?v:[]).map(x=>String(x).trim().slice(0,len)).filter(Boolean).slice(0,n)
export const num=(v:any)=>{if(v===''||v==null)return null;const n=Number(String(v).replace(/[, ]/g,''));if(!Number.isFinite(n)||n<0)throw new Error('Use numbers only for prices.');return n}
export const slugify=(t:string)=>t.toLowerCase().normalize('NFKD').replace(/[^a-z0-9]+/g,'-').replace(/^-|-$/g,'').slice(0,60)
