'use client'
import { useState } from 'react'; import Link from '@/components/Link'; import { loan, pay, vat } from '@/lib/money'; import { mpesa } from '@/lib/tools'; import { VAT } from '@/lib/rates'; import { Icon } from './Icon'
// One amount, and every calculator answers. Each answer says what it assumes, so nobody reads it as a promise.
const k=(n:number)=>'KSh '+Math.round(n).toLocaleString('en-KE'),MAX=100000000
type C={s:string,n:string,i:string,big?:string,say:(a:string)=>string,out:(a:number)=>[string,string],more?:(a:number)=>[string,string][]}
const L:C[]=[
{s:'paye-calculator-kenya',n:'PAYE and net salary',i:'user',big:'v',say:a=>`You earn ${a} a month`,out:a=>['You take home',k(pay(a).net)],more:a=>{const p=pay(a);return [['PAYE',k(p.paye)],['NSSF',k(p.nssf)],['SHIF',k(p.shif)],['Housing levy',k(p.levy)]]}},
{s:'mpesa-charges-calculator',n:'M-Pesa charges',i:'phone',big:'o',say:a=>`You send ${a}`,out:a=>{const m=mpesa(a);return ['The charge is',m?(m.send?k(Number(m.send)):'Free'):'Too much for one go']},more:a=>{const m=mpesa(a);return m?[['To withdraw from an agent',m.out==null?'From KSh 50':k(Number(m.out))],['You need in your account',k(a+Number(m.send))]]:[['Most you can send at once','KSh 250,000'],['Most in one day','KSh 500,000']]}},
{s:'vat-calculator-kenya',n:'VAT calculator',i:'percent',say:a=>`Your price is ${a} before VAT`,out:a=>[`With ${VAT.normal}% VAT`,k(vat(a,VAT.normal,false).total)]},
{s:'loan-calculator-kenya',n:'Loan calculator',i:'coins',say:a=>`You borrow ${a} for 12 months at 14% a year`,out:a=>['You pay each month',k(loan(a,.14/12,12,'equal').first)]},
{s:'profit-margin-calculator',n:'Profit margin',i:'tag',say:a=>`You sell at ${a}, and it cost you 70% of that`,out:a=>['Your profit',k(a*.3)]},
{s:'break-even-calculator',n:'Break-even point',i:'calc',say:a=>`Your costs are ${a} a month, and you keep KSh 100 on each sale`,out:a=>['You need',`${Math.ceil(a/100).toLocaleString('en-KE')} sale${a>100?'s':''}`]},
{s:'business-value-calculator',n:'Business value',i:'handshake',say:a=>`Your business makes ${a} profit a month`,out:a=>['At 2 to 4 years of profit',`${k(a*24)} to ${Math.round(a*48).toLocaleString('en-KE')}`]},
{s:'revenue-multiple-calculator',n:'Revenue multiple',i:'scale',say:a=>`A business costs ${a} and makes KSh 5,000 profit a month`,out:a=>{const m=Math.ceil(a/5000);return ['You get your money back in',`${m.toLocaleString('en-KE')} month${m===1?'':'s'}`]}},
{s:'mrr-calculator',n:'Monthly revenue (MRR)',i:'chart',say:a=>`10 customers each pay you ${a} a month`,out:a=>['You make each month',k(a*10)]},
{s:'arr-calculator',n:'Yearly revenue (ARR)',i:'clock',say:a=>`Customers pay you ${a} a month in total`,out:a=>['You make in a year',k(a*12)]}]
export function Calcs(){const [t,s]=useState('50,000');const a=Math.min(MAX,Number(t.replace(/\D/g,''))||0),set=(v:string)=>{const n=Math.min(MAX,Number(v.replace(/\D/g,''))||0);s(n?n.toLocaleString('en-KE'):'')}
  return <><section className="chero"><div className="wrap"><h1>Free calculators for Kenya</h1><p>Type one amount. All 10 calculators show you an answer.</p>
    <label className="camt"><span className="sr">Amount in Kenyan shillings</span><i aria-hidden="true">KSh</i><input inputMode="numeric" autoComplete="off" value={t} maxLength={14} placeholder="50,000" onChange={e=>set(e.target.value)}/></label>
    <div className="cpre" role="group" aria-label="Quick amounts">{[1000,20000,50000,100000,250000].map(n=><button key={n} type="button" aria-pressed={a===n} onClick={()=>set(String(n))}>{n.toLocaleString('en-KE')}</button>)}</div></div></section>
  <section className="wrap kgrid" aria-label="Calculators">{L.map(c=>{const o=a?c.out(a):null;return <article key={c.s} className={'kcard'+(c.big?' big '+c.big:'')}><div className="ch"><Icon n={c.i} s={22}/><h2><Link href={'/tools/'+c.s}>{c.n}</Link></h2></div><p className="csay">{c.say(a?k(a):'an amount')}</p>
    <div className="co"><span>{o?o[0]:'Answer'}</span><b>{o?o[1]:'Type an amount'}</b></div>{c.more&&a>0&&<dl>{c.more(a).map(([x,y])=><div key={x}><dt>{x}</dt><dd>{y}</dd></div>)}</dl>}<span className="cuse" aria-hidden="true">Use your own numbers<Icon n="right" s={18}/></span></article>})}</section></>}
