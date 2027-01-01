import Link from 'next/link'; import { Icon } from './Icon'
export const Top=({t,s,children}:{t:string,s?:string,children?:React.ReactNode})=><div className="ptop"><div><h1>{t}</h1>{s&&<p className="mut">{s}</p>}</div>{children}</div>
export const Banner=({small,t,h,l}:{small?:string,t:string,h:string,l:string})=><div className="banner"><div>{small&&<p>{small}</p>}<b>{t}</b></div><Link className="btn" href={h}>{l}</Link></div>
export const Tile=({i,c,t,n,f,h}:{i:string,c:string,t:string,n:React.ReactNode,f?:string,h?:string})=>{const b=<><i className={'ti '+c}><Icon n={i} s={22}/></i><div><p>{t}</p><b>{n}</b></div>{f&&<small>{f}</small>}</>;return h?<Link className="tile" href={h}>{b}</Link>:<div className="tile">{b}</div>}
export const hello=()=>{const h=Number(new Intl.DateTimeFormat('en-GB',{hour:'2-digit',hour12:false,timeZone:'Africa/Nairobi'}).format(new Date()));return h<12?'Good morning':h<17?'Good afternoon':'Good evening'}
