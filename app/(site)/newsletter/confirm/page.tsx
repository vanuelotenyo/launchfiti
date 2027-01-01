import { Form } from '@/components/ui'; import { newsletterToken } from '@/lib/actions'
export const metadata={title:'Confirm your subscription',robots:{index:false}}
export default async function P({searchParams}:{searchParams:Promise<{token?:string}>}){const t=(await searchParams).token||'';return <div className="wrap auth stack"><h1 style={{fontSize:28}}>Confirm your subscription</h1><p>Press the button to start getting LaunchFiti Weekly.</p><Form action={newsletterToken} label="Confirm my email" hide hidden={{token:t,do:'go'}}/></div>}
