'use server'
import { me } from './db'; import { SITE } from './config'
export type PageLinks={p:string,s:number,all:string[],main:[string,string][]}
const HOME=()=>`http://127.0.0.1:${process.env.PORT||3000}`,OK=/^\/(?!\/)[^\s"<>\\]*$/,NO=/^\/(api|auth|r|n|pay|admin|dashboard|login|register|forgot|reset|magic|newsletter\/(confirm|unsubscribe))(\/|$)|\.[a-z0-9]{2,5}$/i
const boss=async()=>{const u=await me();if(!u?.role||u.role==='moderator')throw new Error('Not allowed.')}
// Reads pages from this same server, so it works without going out to the internet
const open=(p:string)=>fetch(HOME()+p,{cache:'no-store',redirect:'manual',signal:AbortSignal.timeout(20000),headers:{'x-forwarded-proto':'https','user-agent':'LaunchFiti link check'}})
const path=(h:string,from:string)=>{try{const u=new URL(h.replace(/&amp;/g,'&'),SITE+from);return u.origin===new URL(SITE).origin?u.pathname.replace(/\/$/,'')||'/':''}catch{return ''}}
export async function linkPages(){await boss();const locs=(x:string)=>[...x.matchAll(/<loc>([^<]+)<\/loc>/g)].map(m=>path(m[1],'/')).filter(Boolean),top=locs(await (await open('/sitemap.xml')).text()),l=await Promise.all(top.filter(p=>p.startsWith('/sitemaps/')).map(async p=>locs(await (await open(p)).text())));return [...new Set([...top.filter(p=>!p.startsWith('/sitemaps/')),...l.flat()])].slice(0,1500)}
export async function linkBatch(list:string[],only=false):Promise<PageLinks[]>{await boss();return Promise.all(list.slice(0,12).filter(p=>OK.test(p)).map(async p=>{try{const r=await open(p);if(only||r.status!==200){await r.body?.cancel();return {p,s:r.status,all:[],main:[]}}const t=await r.text(),all=new Set<string>(),main=new Map<string,string>();const cut=t.indexOf('<main'),end=t.indexOf('</main>')
  for(const m of t.matchAll(/<a\b([^>]*)>([\s\S]*?)<\/a>/g)){const h=/\bhref="([^"]*)"/.exec(m[1])?.[1];if(!h||/^(#|mailto:|tel:|javascript:)/.test(h))continue;const to=path(h,p);if(!to||NO.test(to))continue;all.add(to);if(m.index!>cut&&m.index!<end){const w=(m[2].replace(/<img\b[^>]*\balt="([^"]*)"[^>]*>/g,' $1 ').replace(/<[^>]+>/g,' ').replace(/\s+/g,' ').trim()||/aria-label="([^"]+)"/.exec(m[1])?.[1]||'').slice(0,80);if(!main.has(to)||!w)main.set(to,w)}}
  return {p,s:200,all:[...all],main:[...main]}}catch{return {p,s:0,all:[],main:[]}}}))}
