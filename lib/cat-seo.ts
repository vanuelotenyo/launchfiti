import { SUB } from './cat-sub.ts'; import { CHECKS, MAIN } from './cat-main.ts'
// Title, description and buying advice for each category. What staff write in Admin, Categories comes first.
type Seo={title:string,text:string}
const SEO=new Map<string,Seo>();for(const r of (MAIN+SUB).split('\n')){const [s,t,d]=r.split('|');if(d)SEO.set(s,{title:t[0]==='='?t.slice(1):t+(/ Kenya$/.test(t)?'':' in Kenya'),text:d.trim()})}
const ASK=new Map<string,[string,string][]>();for(const r of CHECKS.split('\n')){const i=r.indexOf(' > ');if(i>0)ASK.set(r.slice(0,i),r.slice(i+3).split(' | ').map(x=>{const j=x.indexOf(': ');return [x.slice(0,j),x.slice(j+2)] as [string,string]}))}
export const allSeo=()=>SEO
export const allChecks=()=>ASK
export const checks=(slug:string)=>ASK.get(slug)||[]
// A category staff add later still gets a good title
export const catSeo=(c:{slug:string,name:string,description?:string|null}):Seo=>{const x=SEO.get(c.slug);return {title:x?.title||c.name+' in Kenya',text:c.description||x?.text||`${c.name} for people and businesses in Kenya, with prices, features and contacts.`}}
// "POS systems in Kenya" to "POS systems", for use inside a sentence or a heading
export const short=(t:string)=>t.replace(/ in Kenya$/,'')
// Google shows about 155 letters. Real numbers from the page make each one different.
export const catMeta=(t:string,n:number)=>{const e=n?` See ${n} product${n===1?'':'s'} on LaunchFiti.`:'';const room=158-e.length;return (t.length>room?t.slice(0,room-1).replace(/\s+\S*$/,'').replace(/[,.;:]$/,'')+'.':t)+e}
