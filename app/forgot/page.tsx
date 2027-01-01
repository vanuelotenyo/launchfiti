import { F, Form } from '@/components/ui'; import { forgot } from '@/lib/actions'
export const metadata={title:'Forgot Password',robots:{index:false}}
export default function P(){return <div className="wrap auth stack"><h1 style={{fontSize:30}}>Forgot your password?</h1><Form action={forgot} label="Send link" cls="btn pri full" hide><F label="Your email"><input className="in" type="email" name="email" required autoComplete="email"/></F></Form></div>}
