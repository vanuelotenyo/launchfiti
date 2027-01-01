import 'server-only'
import { cache } from 'react'
import { pub } from './db'
export const CARD='id,slug,name,tagline,logo_url,cover_url,website_url,pricing_model,starting_price,price_period,vote_count,save_count,review_count,rating_avg,is_featured,featured_until,verified_owner,owner_id,product_type,launched_at,status,product_categories(is_main,categories(name,slug)),listings(asking_price,negotiable,revenue_status,show_financials,is_active,sold_at,listing_financials(monthly_revenue,monthly_profit))'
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
