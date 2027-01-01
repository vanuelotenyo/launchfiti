import Link from 'next/link'; import { search } from '@/lib/data'; import { FeatCard } from './Card'; import { AdSlot } from './AdSlot'
// Products that are featured (paid places say Ad). If there are none yet, the newest products show under an honest heading.
export async function Feat({n=6,ad}:{n?:number,ad?:boolean}){let r=await search({featured:true,lim:n}),t='Featured';if(!r.items.length){r=await search({sort:'updated',lim:Math.min(n,4)});t='New on LaunchFiti'}
  return <aside className="fcol" aria-label={t}><h2>{t}</h2>{ad&&<AdSlot place="home"/>}{r.items.map((p:any)=><FeatCard key={p.id} p={p}/>)}<Link className="fc add" href="/advertise"><b>Put your product here</b><p>Show it to people who are looking for software in Kenya.</p></Link></aside>}
