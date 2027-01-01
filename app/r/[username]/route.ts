import { cookies } from 'next/headers'; import { redirect } from 'next/navigation'
export async function GET(_:Request,{params}:{params:Promise<{username:string}>}){const n=(await params).username.toLowerCase();if(/^[a-z0-9-]{3,40}$/.test(n))(await cookies()).set('lf_ref',n,{maxAge:30*86400,httpOnly:true,sameSite:'lax',secure:process.env.NODE_ENV==='production',path:'/'});redirect('/register')}
