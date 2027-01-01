import type { Metadata } from 'next'; import { notFound } from 'next/navigation'; import { cache } from 'react'; import { pub } from '@/lib/db'; import { mainCat } from '@/lib/data'; import { price } from '@/lib/config'; import { FULL, ProductView } from '@/components/ProductView'
export const revalidate=60; type P={params:Promise<{slug:string}>}
export async function generateStaticParams(){return []}
const get=cache(async(slug:string)=>{const {data:p,error}=await pub.from('products').select(FULL).eq('slug',slug).in('status',['published','sold']).maybeSingle();if(error)throw new Error(error.message);if(!p)notFound();return p as any})
export async function generateMetadata({params}:P):Promise<Metadata>{const p=await get((await params).slug),c=mainCat(p);return {title:`${p.name}: ${c?.name||p.product_type} in Kenya`,description:`${p.tagline}. ${price(p)}. See features, prices and reviews on LaunchFiti.`.slice(0,158),alternates:{canonical:'/product/'+p.slug}}}
export default async function Page({params}:P){return <ProductView p={await get((await params).slug)}/>}
