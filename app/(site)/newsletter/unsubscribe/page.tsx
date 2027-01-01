import { Form } from '@/components/ui'; import { newsletterToken } from '@/lib/actions'
export const metadata={title:'Stop LaunchFiti Weekly',robots:{index:false}}
export default async function P({searchParams}:{searchParams:Promise<{token?:string,n?:string}>}){const q=await searchParams,t=q.token||'';return <div className="wrap auth stack"><h1 style={{fontSize:28}}>Stop LaunchFiti Weekly</h1><p>Press the button and we will stop sending you the newsletter.</p><Form action={newsletterToken} label="Unsubscribe" hide hidden={{token:t,do:'stop',n:q.n||''}}/></div>}
