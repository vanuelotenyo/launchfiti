import 'server-only'
import { cache } from 'react'
import { pub } from './db'
export const CARD='id,slug,name,tagline,logo_url,cover_url,website_url,pricing_model,starting_price,price_period,vote_count,save_count,review_count,rating_avg,is_featured,featured_until,featured_spot,verified_owner,owner_id,product_type,launched_at,status,socials,product_categories(is_main,categories(name,slug)),listings(asking_price,negotiable,business_started,revenue_status,show_financials,is_active,sold_at,listing_financials(monthly_revenue,monthly_profit))'
const fail=(e:any)=>{if(e)throw new Error(e.message)}
export const one=(x:any)=>Array.isArray(x)?x[0]:x
export async function byIds(ids:string[]){if(!ids.length)return [];const {data,error}=await pub.from('products').select(CARD).in('id',ids);fail(error);const m=new Map(data!.map((p:any)=>[p.id,p]));return ids.map(i=>m.get(i)).filter(Boolean) as any[]}
export async function search(a:Record<string,any>){const {data,error}=await pub.rpc('search_products',Object.fromEntries(Object.entries(a).filter(([,v])=>v!=null&&v!=='')),{get:true});fail(error);const r=data as any[];return {items:await byIds(r.map(x=>x.id)),total:Number(r[0]?.total||0)}}
export const categories=cache(async()=>{const a:any[]=[];for(let f=0;;f+=1000){const {data,error}=await pub.from('categories').select('id,parent_id,name,slug,description,sort,is_popular,archived,merged_into').order('sort').order('name').range(f,f+999);fail(error);a.push(...data!);if(data!.length<1000)break}return a})
export const counts=cache(async()=>{const {data,error}=await pub.rpc('category_counts',{}, {get:true});fail(error);return new Map<number,number>((data as any[]).map(r=>[r.category_id,Number(r.n)]))})
export const settings=cache(async()=>{const {data}=await pub.from('settings').select('key,value');return Object.fromEntries((data||[]).map((r:any)=>[r.key,r.value])) as any})
export async function ranking(kind:string,lim=20){const {data,error}=await pub.rpc('ranking',{kind,lim},{get:true});fail(error);const r=data as any[];const p=await byIds(r.map(x=>x.product_id));return p.map((x,i)=>({...x,period_votes:Number(r[i].votes)}))}
export const mainCat=(p:any)=>{const l=p.product_categories||[];return one((l.find((c:any)=>c.is_main)||l[0])?.categories)}
export const listing=(p:any)=>{const l=one(p.listings);return l?{...l,fin:one(l.listing_financials)}:null}
export const ads=cache(async(place:string,cat?:number)=>{const {data}=await pub.rpc('show_ads',{p_place:place,...(cat?{p_cat:cat}:{})});return (data||[]) as any[]})

export type Badge={id:number,name:string,about:string,shape:string,color:string,icon:string,note?:string|null}
// Team badges for every product. Kept apart from CARD so products still show if this part of the database is missing.
export const teamBadges=cache(async()=>{const m=new Map<string,Badge[]>();const {data}=await pub.from('product_badges').select('product_id,note,ends_at,badges(id,name,about,shape,color,icon,sort)').order('given_at').limit(1000);for(const r of (data||[]) as any[]){const b=one(r.badges);if(!b||(r.ends_at&&new Date(r.ends_at)<new Date()))continue;m.set(r.product_id,[...(m.get(r.product_id)||[]),{...b,note:r.note}])}for(const l of m.values())l.sort((a:any,b:any)=>a.sort-b.sort);return m})

// Featured products in the order set in Admin. Ones not placed yet go last. A paid place always shows.
export const byPlace=<T extends {id:string}>(l:T[],ids:string[])=>{const m=new Map(ids.map((x,i)=>[x,i]));return [...l].sort((a,b)=>(m.get(a.id)??1e6)-(m.get(b.id)??1e6))}
export const spotRows=(d:any)=>[1,2,3].map(n=>({n,taken:false,held:false,product_id:null,...((d||[]) as any[]).find(x=>x.n===n)})) as {n:number,taken:boolean,held:boolean,product_id:string|null}[]
// life: the 3 fixed places. turn: everything else that is featured, in the order from Admin.
export async function featuredSet(){const [r,st,{data}]=await Promise.all([search({featured:true,lim:60}),settings(),pub.rpc('spots',{},{get:true})]),all=byPlace(r.items as any[],st.featured?.ids||[]);return {life:spotRows(data).map(s=>({...s,p:all.find(p=>p.id===s.product_id)||null})),turn:all.filter(p=>!p.featured_spot)}}
