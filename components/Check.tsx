'use client'
import { useEffect, useRef, useState } from 'react'; import { Icon } from './Icon'
declare global{interface Window{turnstile?:any}}
// The "I am not a robot" box (lib/robot.ts checks the answer). Cloudflare Turnstile when it is set up, our own box when it is not.
export function Check({act}:{act:string}){const [k,s]=useState<string|null>(null);useEffect(()=>s(document.documentElement.dataset.ts||''),[]);return k===null?<div className="chk wait"/>:k?<Turnstile k={k} act={act}/>:<Own/>}
const Trap=()=><label className="hp" aria-hidden="true">Leave this empty<input name="website_2" tabIndex={-1} autoComplete="off"/></label>
let got:Promise<void>|null=null
const load=()=>got||=new Promise<void>((ok,no)=>{if(window.turnstile)return ok();const e=document.createElement('script');e.src='https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit';e.async=true;e.onload=()=>ok();e.onerror=()=>{got=null;e.remove();no()};document.head.append(e)})
function Turnstile({k,act}:{k:string,act:string}){const [v,sv]=useState(''),[st,ss]=useState<''|'ask'|'bad'>(''),el=useRef<HTMLDivElement>(null),box=useRef<HTMLDivElement>(null),id=useRef<string|undefined>(undefined),now=useRef(v),start=useRef(()=>{});now.current=v
  useEffect(()=>{const w=el.current,f=w?.closest('form');if(!w||!f)return;let gone=false,busy=false
    // Loads only when the form is near, so other pages stay fast
    const go=async()=>{if(busy||gone||id.current!==undefined)return;busy=true;try{await load();if(!gone&&box.current)id.current=window.turnstile.render(box.current,{sitekey:k,action:act,language:'en',theme:w.closest('.ft')?'dark':'light',size:w.clientWidth<300?'compact':'flexible','response-field':false,callback:(t:string)=>{sv(t);ss('')},'expired-callback':()=>sv(''),'timeout-callback':()=>sv(''),'error-callback':()=>{sv('');ss('bad');return true}})}catch{if(!gone)ss('bad')}busy=false}
    start.current=()=>{ss('');if(id.current!==undefined)window.turnstile?.reset(id.current);else go()}
    const see=new IntersectionObserver(l=>{if(l.some(x=>x.isIntersecting)){see.disconnect();go()}},{rootMargin:'250px'});see.observe(w);f.addEventListener('focusin',go)
    // An answer works once, so ask for a new one after each send
    const send=(e:Event)=>{if(!now.current){e.preventDefault();e.stopPropagation();ss(x=>x==='bad'?x:'ask');go()}else setTimeout(()=>{if(!gone){sv('');if(id.current!==undefined)window.turnstile?.reset(id.current)}},50)}
    f.addEventListener('submit',send,true);return()=>{gone=true;see.disconnect();f.removeEventListener('focusin',go);f.removeEventListener('submit',send,true);if(id.current!==undefined)window.turnstile?.remove(id.current);id.current=undefined}},[k,act])
  return <div className="chk ts" ref={el}><input type="hidden" name="cf-turnstile-response" value={v}/><div className="tsb" ref={box}/>{st==='ask'&&<p role="alert">Please wait for the check above, or tick it, then try again.</p>}{st==='bad'&&<p role="alert">The check did not load. Look at your internet or ad blocker. <button type="button" onClick={()=>start.current()}>Try again</button></p>}<Trap/></div>}
function Own(){const [v,sv]=useState(''),[st,ss]=useState<'idle'|'work'|'ok'|'bad'|'ask'>('idle'),el=useRef<HTMLDivElement>(null),now=useRef(st),run=useRef(0);now.current=st
  const solve=async()=>{const me=++run.current;sv('');ss('work');try{const at=Date.now(),{t,b}=await (await fetch('/api/check',{cache:'no-store'})).json(),e=new TextEncoder();for(let n=0;run.current===me;n++){const x=t+'.'+n,h=new DataView(await crypto.subtle.digest('SHA-256',e.encode(x)));if(h.getUint32(0)>>>(32-b)===0){await new Promise(r=>setTimeout(r,Math.max(0,1400-(Date.now()-at))));if(run.current===me){sv(x);ss('ok')}return}}}catch{if(run.current===me)ss('bad')}}
  useEffect(()=>{const f=el.current?.closest('form');if(!f)return
    // An answer works once, so get a new one quietly after each send
    const send=(e:Event)=>{if(now.current!=='ok'){e.preventDefault();e.stopPropagation();if(now.current!=='work')ss('ask');el.current?.querySelector('button')?.focus()}else setTimeout(()=>{if(el.current)solve()},50)}
    f.addEventListener('submit',send,true);return()=>{run.current++;f.removeEventListener('submit',send,true)}},[])
  return <div className={'chk '+st} ref={el}><input type="hidden" name="sum" value={v}/><button type="button" role="checkbox" aria-checked={st==='ok'} onClick={e=>{if(e.isTrusted&&st!=='ok'&&st!=='work')solve()}}><i>{st==='ok'&&<Icon n="check" s={19}/>}</i><span>{st==='ok'?'You are human':st==='work'?'Checking...':'I am not a robot'}</span><Icon n="shield" s={20}/></button>{st==='ask'&&<p role="alert">Please tick this box first.</p>}{st==='bad'&&<p role="alert">We could not check. Look at your internet and tick again.</p>}<label className="hp" aria-hidden="true">Leave this empty<input name="website_2" tabIndex={-1} autoComplete="off"/></label></div>}
