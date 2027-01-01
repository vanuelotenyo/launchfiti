import { SITE } from '@/lib/config'; import { pub } from '@/lib/db'; import { categories, counts } from '@/lib/data'; import { TOOLS } from '@/lib/tools'
export const dynamic='force-dynamic'
export async function GET(_:Request,{params}:{params:Promise<{type:string}>}){const t=(await params).type.replace('.xml','');let u:[string,string?][]=[]
  if(t==='pages')u=['','/products','/categories','/launches','/marketplace','/rankings/weekly','/rankings/monthly','/awards','/tools',...TOOLS.map(x=>'/tools/'+x.slug),'/badges','/newsletter','/pricing','/about','/contact','/help','/faq','/privacy','/terms','/community-guidelines'].map(x=>[x])
  else if(t==='products'){for(let f=0;;f+=1000){const {data}=await pub.from('products').select('slug,updated_at').in('status',['published','sold']).order('created_at').range(f,f+999);u.push(...(data||[]).map((p:any)=>['/product/'+p.slug,p.updated_at] as [string,string]));if((data?.length||0)<1000)break}}
  else if(t==='categories'){const [c,n]=await Promise.all([categories(),counts()]);u=c.filter(x=>!x.archived&&n.get(x.id)).map(x=>['/category/'+x.slug])}
  else if(t==='founders'){const {data}=await pub.from('products').select('profiles!products_owner_id_fkey!inner(username,is_public)').in('status',['published','sold']).limit(1000);u=[...new Set((data||[]).map((x:any)=>x.profiles).filter((x:any)=>x?.is_public).map((x:any)=>'/founder/'+x.username))].map(x=>[x as string])}
  else return new Response('Not found',{status:404})
  return new Response(`<?xml version="1.0" encoding="UTF-8"?><urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">${u.map(x=>`<url><loc>${SITE}${x[0]}</loc>${x[1]?`<lastmod>${x[1].slice(0,10)}</lastmod>`:''}</url>`).join('')}</urlset>`,{headers:{'content-type':'application/xml'}})}
