'use client'
import { useEffect, useRef, useState } from 'react'; import Link from './Link'; import { Icon } from './Icon'
// Shows 3 choices at a time. The arrows, a swipe or the keyboard bring the next 3.
export function Trio({items,label}:{items:[string,string,string,string][],label:string}){const box=useRef<HTMLDivElement>(null),[pg,s]=useState(0),n=Math.ceil(items.length/3)
  useEffect(()=>{const e=box.current;if(!e)return;const f=()=>s(Math.round(e.scrollLeft/Math.max(1,e.clientWidth)));e.addEventListener('scroll',f,{passive:true});return()=>e.removeEventListener('scroll',f)},[])
  const go=(k:number)=>{const e=box.current,t=(k+n)%n;if(e)e.scrollTo({left:t*(e.clientWidth+12),behavior:matchMedia('(prefers-reduced-motion:reduce)').matches?'auto':'smooth'})}
  return <nav className="trio" aria-label={label}><button type="button" className="tch" aria-label="Show the 3 before" onClick={()=>go(pg-1)}><Icon n="left" s={23}/></button><div className="tvw" ref={box}>{items.map(([t,h,i,d])=><Link key={t} href={h} aria-current={h==='/'?'page':undefined}><i><Icon n={i} s={22}/></i><span><b>{t}</b><small>{d}</small></span></Link>)}</div><button type="button" className="tch" aria-label="Show the next 3" onClick={()=>go(pg+1)}><Icon n="right" s={23}/></button><div className="tdt" aria-hidden="true">{Array.from({length:n},(_,k)=><u key={k} className={k===pg?'on':''}/>)}</div></nav>}
