'use client'
import { usePathname, useRouter, useSearchParams } from 'next/navigation'; import { Suspense, useEffect, useRef, useState } from 'react'
// Makes moving between pages feel instant. While someone reads, it quietly loads the pages they are most likely to open next, so a click has nothing to wait for.
// It loads few pages on phones and none when the person saves data. Pages that change something just by opening are never loaded early.
const NO=/^\/(api|pay|auth|r|n|badge|newsletter|waitlist|dashboard\/(notifications|export)|login|register|forgot|reset|magic)(\/|$)|\/picture$|\.[a-z0-9]{2,5}$/i,KEEP=110000,got=new Map<string,number>()
const inside=(a:HTMLAnchorElement|null|undefined)=>{if(!a||!a.getAttribute('href')||a.target==='_blank'||a.hasAttribute('download'))return '';let u:URL;try{u=new URL(a.href)}catch{return ''}if(u.origin!==location.origin||NO.test(u.pathname)||(u.pathname===location.pathname&&u.search===location.search))return '';return u.pathname+u.search}
const poor=()=>{const c=(navigator as any).connection;return !!c&&(c.saveData||/2g/.test(c.effectiveType||''))}
function Run(){const r=useRouter(),p=usePathname(),q=useSearchParams().toString(),[on,s]=useState(false),t=useRef<any>(null)
  const take=(h:string)=>{const x=got.get(h);if(x&&Date.now()-x<KEEP)return false;got.set(h,Date.now());try{r.prefetch(h,{kind:'full'} as any)}catch{}return true}
  useEffect(()=>{clearTimeout(t.current);s(false)},[p,q])
  // Point, touch or tab to a link: load it now. Click: show a thin line at the top if it is not ready.
  useEffect(()=>{const near=(e:Event)=>{const h=inside((e.target as HTMLElement).closest?.('a'));if(h&&!(poor()&&e.type==='pointerover'))take(h)},click=(e:MouseEvent)=>{if(e.defaultPrevented&&!(e.target as HTMLElement).closest?.('a')||e.button||e.ctrlKey||e.metaKey||e.shiftKey)return;const h=inside((e.target as HTMLElement).closest?.('a'));if(!h||h.split('#')[0]===location.pathname+location.search)return;clearTimeout(t.current);t.current=setTimeout(()=>{s(true);t.current=setTimeout(()=>s(false),12000)},120)}
    const E=['pointerover','touchstart','focusin'];E.forEach(x=>document.addEventListener(x,near,{passive:true}));document.addEventListener('click',click,true);return()=>{E.forEach(x=>document.removeEventListener(x,near));document.removeEventListener('click',click,true)}},[]) // eslint-disable-line
  // When the page is quiet: first the cards on the screen, then the main menu, then other links
  useEffect(()=>{if(poor())return;let stop=false,n=0;const small=innerWidth<900,max=small?7:16,box=()=>{const seen=new Set<string>(),l:string[]=[];for(const g of ['.snav a','main .pgrid h3 a','main .ccard','main .list h3 a,main .ofc','nav.main>a,.dealb a,.tabbar a','main a'])for(const a of document.querySelectorAll<HTMLAnchorElement>(g)){const b=a.getBoundingClientRect();if(!b.width||b.bottom<0||b.top>innerHeight)continue;const h=inside(a);if(h&&!seen.has(h)){seen.add(h);l.push(h)}}return l}
    const go=()=>{if(stop||n>=max||document.hidden)return;const h=box().find(x=>!(Date.now()-(got.get(x)||0)<KEEP));if(h){take(h);n++}w=setTimeout(go,h?(small?450:220):1500)};let w=setTimeout(go,small?1800:900);return()=>{stop=true;clearTimeout(w)}},[p,q]) // eslint-disable-line
  return <span className={'fastbar'+(on?' on':'')} aria-hidden="true"/>}
export const Fast=()=><Suspense fallback={null}><Run/></Suspense>
