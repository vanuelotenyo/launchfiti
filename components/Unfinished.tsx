'use client'
import { useEffect, useState } from 'react'; import Link from './Link'; import { Icon } from './Icon'; import { useMe } from './Me'
// Shows a listing that someone started on this device and did not finish
export function Unfinished(){const m=useMe(),[x,s]=useState<{n:string,h:string}|null>(null);useEffect(()=>{if(!m.ready)return;try{const d=JSON.parse(localStorage.getItem(`lf-listing-${m.id||'guest'}-new`)||localStorage.getItem('lf-listing-guest-new')||'null')?.d;if(d&&(d.name||d.website_url))s({n:d.name||d.website_url.replace(/^https?:\/\//,''),h:m.id?'/dashboard/products/new':'/get-listed/start'})}catch{}},[m.ready,m.id]);if(!x)return null
  return <Link href={x.h} className="gl-back"><i><Icon n="history" s={24}/></i><span><b>Continue {x.n}</b><small>You started this listing. Your work is still here.</small></span><em>Continue<Icon n="right" s={18}/></em></Link>}
