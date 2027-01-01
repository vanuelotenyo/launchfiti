import Link from './Link'; import { Icon } from './Icon'; import { Steps } from './Journey'
type S=[string,string,string,string]; type T={i:string,t:string,d:string,s:S[],a?:[string,string],more?:string}
const team:S=['search','Team checking','Happening now','cur'],sent=(t='Sent'):S=>['send',t,'Just now','yes']
// What we say after each form. Only forms that our staff really check say that the team is checking.
const K:Record<string,T>={
  advert:{i:'megaphone',t:'Thank you for your advert request',d:'Our team is going through it now. We will email you the price and the free dates soon.',s:[sent(),team,['mail','Price by email','You say yes','']],a:['See software','/products'],more:'Ask for another advert'},
  deal:{i:'ticket',t:'Thank you for your deal',d:'Our team is going through it now. It will be confirmed soon, and we will email you.',s:[sent('Submitted'),team,['check','Approved','Members can use it','']]},
  claim:{i:'handshake',t:'Thank you for claiming this page',d:'Our team is checking that you own it. We will confirm by email soon.',s:[sent('Requested'),team,['check','It is yours','You can edit it','']]},
  contact:{i:'chat',t:'Thank you for writing to us',d:'Our team has your message and will answer you by email soon.',s:[sent(),['eye','Team reading','Happening now','cur'],['mail','Our answer','By email','']],a:['Back to the homepage','/'],more:'Write another message'},
  report:{i:'shield',t:'Thank you for telling us',d:'Our team is going through your report now. You help keep LaunchFiti safe.',s:[sent('Reported'),team,['check','We act on it','If something is wrong','']]},
  inquiry:{i:'send',t:'Thank you. Your message is on its way',d:'The seller has it now and will reply to you by email or phone.',s:[sent(),['eye','Seller reads it','Waiting','cur'],['chat','You talk','By email or phone','']]},
  list:{i:'mail',t:'Thank you. One last step',d:'We sent you an email. Open it and press the button to finish.',s:[['check','Signed up','Just now','yes'],['mail','Open our email','Your turn now','cur'],['star','All done','You are on the list','']]},
  magic:{i:'sparkles',t:'Check your email',d:'We sent you a magic link. Open it and press Log me in. Look in the spam folder too.',s:[['send','Link sent','Just now','yes'],['mail','Open our email','Your turn now','cur'],['star','You are in','No password needed','']],more:'Use another email'},
  join:{i:'rocket',t:'Thank you for joining LaunchFiti',d:'We sent you an email. Open it and press the link to finish. Look in the spam folder too.',s:[['user','Account made','Just now','yes'],['mail','Open our email','Your turn now','cur'],['rocket','Start','List or find software','']],a:['Log in','/login']},
  review:{i:'star',t:'Thank you for your review',d:'It is live now. It helps other Kenyan businesses choose well.',s:[['pen','Written','Just now','yes'],['check','Live','Everyone can read it','yes']]}}
export type ThanksKind=keyof typeof K
export const Burst=()=><span className="burst" aria-hidden="true">{Array.from({length:14},(_,i)=><u key={i} style={{'--a':(i-6.5)*16+'deg','--d':(i%3)*18+64+'px'} as any}/>)}</span>
export function Thanks({k,again}:{k:string,again?:()=>void}){const x=K[k];if(!x)return null;return <div className="thx" role="status"><span className="stic"><Icon n={x.i} s={38}/><Burst/></span><h2>{x.t}</h2><p>{x.d}</p><Steps s={x.s}/>{(x.a||(x.more&&again))&&<div className="row">{x.a&&<Link className="btn pri" href={x.a[1]}>{x.a[0]}</Link>}{x.more&&again&&<button type="button" className="btn" onClick={again}>{x.more}</button>}</div>}</div>}
