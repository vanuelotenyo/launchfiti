'use client'
import { usePathname } from 'next/navigation'; import Link from './Link'; import { Icon } from './Icon'; import { RELATED } from '@/lib/related'
// The links are in the page from the start, so search engines can follow them
export const Next=({t,l}:{t:string,l:[string,string,string][]})=><nav className="rel" aria-label={t}><h2>{t}</h2><ul>{l.map(([h,n,d])=><li key={h}><Link href={h}><span><b>{n}</b><small>{d}</small></span><Icon n="right" s={19}/></Link></li>)}</ul></nav>
export function Related(){const p=usePathname().replace(/\/$/,''),l=RELATED[p];return l?<div className="wrap wide relw"><Next t="You may also need" l={l}/></div>:null}
