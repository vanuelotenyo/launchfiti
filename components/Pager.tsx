import Link from '@/components/Link'
export const pageNo=(s:any)=>Math.min(1000,Math.max(1,parseInt(s?.page)||1))
// Keeps the other words in the address, such as a search or a filter
export const pageLink=(base:string,s:Record<string,any>={})=>(n:number)=>{const p=new URLSearchParams();for(const [k,v] of Object.entries(s))if(v&&typeof v==='string'&&k!=='page')p.set(k,v);if(n>1)p.set('page',String(n));return base+(p.size?'?'+p:'')}
export function Pager({page,total,per,href}:{page:number,total:number,per:number,href:(n:number)=>string}){const last=Math.ceil(total/per);if(last<2)return null;const l=[...new Set([1,page-1,page,page+1,last])].filter(n=>n>=1&&n<=last).sort((a,b)=>a-b)
  return <nav className="pages" aria-label="Pages">{page>1?<Link rel="prev" className="pn" href={href(page-1)}>Previous</Link>:<span className="pn off">Previous</span>}<ol>{l.map((n,i)=><li key={n}>{i>0&&n-l[i-1]>1&&<i aria-hidden="true">...</i>}<Link href={href(n)} aria-label={'Page '+n} aria-current={n===page?'page':undefined}>{n}</Link></li>)}</ol><small>Page {page} of {last}</small>{page<last?<Link rel="next" className="pn" href={href(page+1)}>Next</Link>:<span className="pn off">Next</span>}</nav>}
