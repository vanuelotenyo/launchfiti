import { Top } from '@/components/Bits'
import { needUser } from '@/lib/db'; import { byIds } from '@/lib/data'; import { Empty, Grid } from '@/components/Card'
export default async function P(){const u=await needUser('/dashboard/saved');const {data}=await u.db.from('bookmarks').select('product_id').order('created_at',{ascending:false}).limit(200);const l=await byIds((data||[]).map(x=>x.product_id));return <div className="stack"><Top t="Saved"/>{l.length?<Grid items={l}/>:<Empty text="Nothing saved yet. Press the save icon on any product." href="/products" label="Browse Products"/>}</div>}
