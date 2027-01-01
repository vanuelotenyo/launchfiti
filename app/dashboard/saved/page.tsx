import { redirect } from 'next/navigation'
import { Pager, pageLink, pageNo } from '@/components/Pager'
import { Top } from '@/components/Bits'
import { needUser } from '@/lib/db'; import { byIds } from '@/lib/data'; import { Empty, Grid } from '@/components/Card'
export default async function P({searchParams}:{searchParams:Promise<Record<string,string>>}){const sp=await searchParams,pg=pageNo(sp);const u=await needUser('/dashboard/saved');const {data,count}=await u.db.from('bookmarks').select('product_id',{count:'exact'}).order('created_at',{ascending:false}).range((pg-1)*12,pg*12-1);const l=await byIds((data||[]).map(x=>x.product_id));if(pg>1&&!data?.length)redirect(pageLink('/dashboard/saved',sp)(1));return <div className="stack"><Top t="Saved"/>{l.length?<Grid items={l}/>:<Empty text="Nothing saved yet. Press the save icon on any product." href="/products" label="Browse Products"/>}<Pager page={pg} total={count||0} per={12} href={pageLink('/dashboard/saved',sp)}/></div>}
