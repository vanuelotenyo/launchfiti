import { Brand } from './Brand'; import { whats } from '@/lib/journey'
// The ways to reach a person directly. Only what they gave is shown.
export function Reach({phone,whatsapp,email,text,subject,rel='noopener'}:{phone?:string|null,whatsapp?:string|null,email?:string|null,text:string,subject:string,rel?:string}){let w='';try{w=whats(whatsapp)||''}catch{}
  if(!phone&&!w&&!email)return null;const e=encodeURIComponent
  return <div className="reach">{phone&&<a data-out href={'tel:'+phone.replace(/[^\d+]/g,'')}><Brand n="phone" s={34}/>Call now</a>}{w&&<a data-out href={`https://wa.me/${w}?text=${e(text)}`} target="_blank" rel={rel}><Brand n="whatsapp" s={34}/>WhatsApp</a>}{email&&<a data-out href={`mailto:${email}?subject=${e(subject)}`}><Brand n="email" s={34}/>Email</a>}</div>}
