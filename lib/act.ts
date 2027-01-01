import 'server-only'
import { headers } from 'next/headers'; import { updateTag } from 'next/cache'
export type R={ok?:string,error?:string}|null
export const s=(f:FormData,k:string,n=3000)=>String(f.get(k)??'').trim().slice(0,n)
export const msg=(e:any):R=>({error:/violates check|invalid input|out of range/.test(e.message)?'Please check the details you typed.':/fetch failed/.test(e.message)?'No connection. Please try again.':e.message})
export const hits=new Map<string,number[]>()
export async function limit(key:string,max:number,mins:number){const h=await headers();const ip=h.get('cf-connecting-ip')||(h.get('x-forwarded-for')||'').split(',').pop()!.trim()||'x',k=key+ip,now=Date.now(),l=(hits.get(k)||[]).filter(t=>now-t<mins*60000);if(hits.size>20000)hits.clear();l.push(now);hits.set(k,l);if(l.length>max)throw new Error('Too many tries. Please wait a few minutes.')}
export const fresh=()=>updateTag('public')
export const url=(v:any)=>{const t=String(v||'').trim().slice(0,500);if(!t)return null;const x=/^https?:\/\//i.test(t)?t:'https://'+t;try{return new URL(x).href}catch{throw new Error('This link is not correct: '+t)}}
export const img=(v:any)=>{const t=String(v||'');return t.startsWith(process.env.NEXT_PUBLIC_SUPABASE_URL+'/storage/v1/object/public/media/')||/^\/listings\/[\w-]+\.webp$/.test(t)?t:null}
export const list=(v:any,n:number,len=120)=>(Array.isArray(v)?v:[]).map(x=>String(x).trim().slice(0,len)).filter(Boolean).slice(0,n)
export const num=(v:any)=>{if(v===''||v==null)return null;const n=Number(String(v).replace(/[, ]/g,''));if(!Number.isFinite(n)||n<0)throw new Error('Use numbers only for prices.');return n}
export const slugify=(t:string)=>t.toLowerCase().normalize('NFKD').replace(/[^a-z0-9]+/g,'-').replace(/^-|-$/g,'').slice(0,60)
