import 'server-only'
import { createClient } from '@supabase/supabase-js'
import { createServerClient } from '@supabase/ssr'
import { cookies } from 'next/headers'
import { redirect } from 'next/navigation'
import { cache } from 'react'
import { SUPA, KEY } from './config'
const opt={auth:{persistSession:false,autoRefreshToken:false}}
// Public pages: same answer for everyone, refreshed every minute
export const pub=createClient(SUPA,KEY,{...opt,global:{fetch:(u:any,i:any)=>fetch(u,{...i,next:{revalidate:60,tags:['public']}})}})
export async function userDb(){const jar=await cookies();return createServerClient(SUPA,KEY,{cookies:{getAll:()=>jar.getAll(),setAll:l=>{try{l.forEach(c=>jar.set(c.name,c.value,c.options))}catch{}}}})}
export const adminDb=()=>process.env.SUPABASE_SECRET_KEY?createClient(SUPA,process.env.SUPABASE_SECRET_KEY,opt):null
export const me=cache(async()=>{const db=await userDb();const {data}=await db.auth.getUser();if(!data.user)return null
  const [{data:profile},{data:roles}]=await Promise.all([db.from('profiles').select('*').eq('id',data.user.id).single(),db.from('user_roles').select('role').eq('user_id',data.user.id)])
  const role=roles?.[0]?.role as string|undefined;return {id:data.user.id,email:data.user.email!,profile,role,db}})
export async function needUser(next='/dashboard'){const u=await me();if(!u)redirect('/login?next='+encodeURIComponent(next));return u}
export async function needStaff(admin=false){const u=await needUser('/admin');if(!u.role||(admin&&u.role==='moderator'))redirect('/dashboard');return u}
