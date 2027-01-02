import { LdFaq } from './Ld'; import { Icon } from './Icon'
export const Faq=({q,t='Questions people ask'}:{q?:[string,string][],t?:string})=>q?.length?<section style={{margin:'40px 0',maxWidth:860}}><LdFaq q={q}/><h2 style={{marginBottom:14}}>{t}</h2><div className="faq">{q.map(x=><details key={x[0]}><summary>{x[0]}<Icon n="down" s={18}/></summary><p>{x[1]}</p></details>)}</div></section>:null
