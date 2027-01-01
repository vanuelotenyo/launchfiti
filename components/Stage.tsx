import { Icon } from './Icon'
const S:[string,string][]=[['send','Sent'],['eye','Seen'],['chat','Talking'],['handshake','Accepted'],['search','Checking'],['trophy','Sold']],AT:Record<string,number>={pending:0,viewed:1,discussion:2,counteroffer:2,accepted:3,due_diligence:4,completed:5}
export const ended=(s:string)=>!(s in AT)
export function Stage({s}:{s:string}){const at=AT[s]??-1;return at<0?null:<ol className="stage" aria-label="Offer progress">{S.map((x,i)=><li key={x[1]} className={i<at||at===5?'yes':i===at?'cur':''} aria-current={i===at?'step':undefined}><i><Icon n={i<at?'check':x[0]} s={19}/></i><span>{x[1]}</span></li>)}</ol>}
// How close an amount is to the asking price
export const Near=({a,ask}:{a:number,ask?:number|null})=>{if(!ask)return null;const p=a/ask*100;return <div className="near"><div aria-hidden="true"><u style={{width:Math.min(100,p)+'%'}}/></div><span>{Math.round(p)}% of the asking price</span></div>}
