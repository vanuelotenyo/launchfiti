'use client'
import { Children, useEffect, useRef, useState } from 'react'
// Shows one card at a time and changes it by itself. It waits while someone points at it, reads it with a keyboard, or asked for less motion.
export function Rotate({children,start=0,every=9000}:{children:React.ReactNode,start?:number,every?:number}){const a=Children.toArray(children),n=a.length,[i,s]=useState(n?start%n:0),hold=useRef(false)
  useEffect(()=>{if(n<2||matchMedia('(prefers-reduced-motion:reduce)').matches)return;const t=setInterval(()=>{if(!hold.current&&!document.hidden)s(x=>(x+1)%n)},every);return()=>clearInterval(t)},[n,every])
  if(n<2)return <>{a}</>
  return <div className="rot" onPointerEnter={()=>{hold.current=true}} onPointerLeave={()=>{hold.current=false}} onFocus={()=>{hold.current=true}} onBlur={()=>{hold.current=false}}>{a.map((c,k)=><div key={k} className={k===i%n?'on':''} aria-hidden={k!==i%n}>{c}</div>)}<span className="rdots" aria-hidden="true">{a.slice(0,8).map((_,k)=><u key={k} className={k===(i%n)%8?'on':''}/>)}</span></div>}
