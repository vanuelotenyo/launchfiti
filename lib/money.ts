import { LEVY, NSSF, PAYE, SHIF } from './rates.ts'
// The sums behind the tax, pay and loan calculators. Tested in tests/money.test.mjs.
export const num=(t:string)=>{const n=Number(String(t||'').replace(/[, ]/g,''));return Number.isFinite(n)&&n>0?n:0}
export const tax=(t:number)=>{let s=0,low=0;for(const [top,r] of PAYE.bands){if(t<=low)break;s+=(Math.min(t,top)-low)*r;low=top}return s}
export type Pay={gross:number,nssf:number,shif:number,levy:number,pension:number,taxable:number,before:number,relief:number,paye:number,other:number,net:number,cost:number}
export function pay(gross:number,o:{pension?:number,insurance?:number,other?:number}={}):Pay{const g=Math.max(0,gross),nssf=Math.min(g,NSSF.upper)*NSSF.rate,shif=g?Math.max(SHIF.min,g*SHIF.rate):0,levy=g*LEVY,pension=o.pension||0,other=o.other||0
  const taxable=Math.max(0,g-Math.min(PAYE.pensionMax,nssf+pension)-shif-levy),before=tax(taxable),relief=Math.min(before,PAYE.relief+Math.min(PAYE.insuranceMax,(o.insurance||0)*PAYE.insurance)),paye=before-relief
  return {gross:g,nssf,shif,levy,pension,taxable,before,relief,paye,other,net:g-nssf-shif-levy-pension-paye-other,cost:g+nssf+levy}}
// The gross pay that leaves this much to take home
export function grossFor(net:number,o:Parameters<typeof pay>[1]={}){if(!(net>0))return 0;let a=0,b=(net+(o.pension||0)+(o.other||0))*2+5000;for(let i=0;i<80;i++){const m=(a+b)/2;if(pay(m,o).net<net)a=m;else b=m}return b}
export const vat=(amount:number,rate:number,has:boolean)=>{const without=has?amount/(1+rate/100):amount,v=without*rate/100;return {without,vat:v,total:without+v}}
export type Kind='equal'|'falling'|'flat'
export type Row={n:number,pay:number,interest:number,main:number,left:number}
// rate is for one month, as a number like 0.01 for 1%
export function loan(amount:number,rate:number,months:number,kind:Kind):{rows:Row[],interest:number,total:number,first:number,last:number}{const n=Math.round(months),rows:Row[]=[];if(!(amount>0)||n<1||n>600||rate<0)return {rows,interest:0,total:0,first:0,last:0}
  const emi=rate?amount*rate/(1-(1+rate)**-n):amount/n;let left=amount
  for(let i=1;i<=n;i++){const interest=kind==='flat'?amount*rate:left*rate,main=kind==='equal'?emi-interest:amount/n;left=Math.max(0,left-main);rows.push({n:i,pay:main+interest,interest,main,left:i===n?0:left})}
  const interest=rows.reduce((a,r)=>a+r.interest,0);return {rows,interest,total:amount+interest,first:rows[0].pay,last:rows[n-1].pay}}
// What a flat rate really costs: the reducing balance rate that gives the same monthly payment
export function trueRate(amount:number,payment:number,months:number){if(payment*months<=amount)return 0;let a=0,b=1;for(let i=0;i<80;i++){const m=(a+b)/2;if(amount*m/(1-(1+m)**-months)<payment)a=m;else b=m}return b}
