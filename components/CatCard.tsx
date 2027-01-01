import Link from '@/components/Link'; import { Icon } from './Icon'; import { catIcon } from '@/lib/cats'
export type Cat={name:string,slug:string,n:number,kids:string[],more?:number}
// i gives each card one of four brand colours, so the grid looks lively and stays the same on every visit
export const CatCard=({c,i}:{c:Cat,i:number})=><Link className={'ccard k'+i%4} href={'/category/'+c.slug}><i><Icon n={catIcon(c.slug)} s={27}/></i><h3>{c.name}</h3>{c.kids.length>0&&<p>{c.kids.slice(0,3).join(', ')}</p>}<span>{c.n>0?<b>{c.n} {c.n===1?'product':'products'}</b>:<em>Open for listings</em>}<Icon n="right" s={19}/></span></Link>
