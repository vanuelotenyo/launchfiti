'use client'
import { useState } from 'react'; import Link from '@/components/Link'; import { Icon } from './Icon'
type L={slug:string,name:string,price:number,benefits:string[]}; const K=(n:number)=>'KSh '+n.toLocaleString('en-KE')
// One card for the month and the year, with a switch
export function PlanPick({m,y}:{m?:L,y?:L}){const [yr,s]=useState(!m),l=(yr?y:m)||m||y!,save=m&&y?m.price*12-y.price:0
  return <article className="plan featured best"><header><i><Icon n="crown" s={26}/></i><div><h2>Featured</h2><p>When you want to be seen</p></div></header>{m&&y&&<div className="sw2" role="group" aria-label="How long">{([['Month',false],['Year',true]] as [string,boolean][]).map(x=><button key={x[0]} type="button" aria-pressed={yr===x[1]} onClick={()=>s(x[1])}>{x[0]}</button>)}</div>}<p className="amt"><b>{K(l.price)}</b><span>{yr?'for one year':'for one month'}</span></p>{save>0&&<p className="sav">{yr?`You save ${K(save)}`:`Pay for a year and save ${K(save)}`}</p>}<Link className="btn full lite" href={'/dashboard/featured?plan='+l.slug}>Get featured<Icon n="right" s={18}/></Link><ul>{l.benefits.map(b=><li key={b}><Icon n="check" s={18}/>{b}</li>)}</ul></article>}
