import { medal } from '@/lib/medal'
export const Medal=({b,s=96,label}:{b:{shape:string,color:string,icon:string},s?:number,label?:string})=><span className="medal" suppressHydrationWarning style={{width:s}} title={label} dangerouslySetInnerHTML={{__html:medal(b,s,label)}}/>
