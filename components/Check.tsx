'use client'
// The "I am not a robot" box (lib/robot.ts checks the answer)
import { useEffect, useRef, useState } from 'react'; import { Icon } from './Icon'
export function Check(){const [v,sv]=useState(''),[st,ss]=useState<'idle'|'work'|'ok'|'bad'|'ask'>('idle'),el=useRef<HTMLDivElement>(null),now=useRef(st),run=useRef(0);now.current=st
  const solve=async()=>{const me=++run.current;sv('');ss('work');try{const at=Date.now(),{t,b}=await (await fetch('/api/check',{cache:'no-store'})).json(),e=new TextEncoder();for(let n=0;run.current===me;n++){const x=t+'.'+n,h=new DataView(await crypto.subtle.digest('SHA-256',e.encode(x)));if(h.getUint32(0)>>>(32-b)===0){await new Promise(r=>setTimeout(r,Math.max(0,1400-(Date.now()-at))));if(run.current===me){sv(x);ss('ok')}return}}}catch{if(run.current===me)ss('bad')}}
  useEffect(()=>{const f=el.current?.closest('form');if(!f)return
    // An answer works once, so get a new one quietly after each send
    const send=(e:Event)=>{if(now.current!=='ok'){e.preventDefault();e.stopPropagation();if(now.current!=='work')ss('ask');el.current?.querySelector('button')?.focus()}else setTimeout(()=>{if(el.current)solve()},50)}
    f.addEventListener('submit',send,true);return()=>{run.current++;f.removeEventListener('submit',send,true)}},[])
  return <div className={'chk '+st} ref={el}><input type="hidden" name="sum" value={v}/><button type="button" role="checkbox" aria-checked={st==='ok'} onClick={e=>{if(e.isTrusted&&st!=='ok'&&st!=='work')solve()}}><i>{st==='ok'&&<Icon n="check" s={19}/>}</i><span>{st==='ok'?'You are human':st==='work'?'Checking...':'I am not a robot'}</span><Icon n="shield" s={20}/></button>{st==='ask'&&<p role="alert">Please tick this box first.</p>}{st==='bad'&&<p role="alert">We could not check. Look at your internet and tick again.</p>}<label className="hp" aria-hidden="true">Leave this empty<input name="website_2" tabIndex={-1} autoComplete="off"/></label></div>}
