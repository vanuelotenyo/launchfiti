import { F, Form } from '@/components/ui'; import { reset } from '@/lib/actions'; import { needUser } from '@/lib/db'
export const metadata={title:'New Password',robots:{index:false}}
export default async function P(){await needUser('/reset');return <div className="wrap auth stack"><h1 style={{fontSize:30}}>Choose a new password</h1><Form action={reset} label="Save password" cls="btn pri full"><F label="New password" hint="At least 8 characters"><input className="in" type="password" name="password" required minLength={8} autoComplete="new-password"/></F></Form></div>}
