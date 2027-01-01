import 'server-only'
import { createClient } from '@supabase/supabase-js'
import { createServerClient } from '@supabase/ssr'
import { cookies, headers } from 'next/headers'
import { redirect } from 'next/navigation'
import { cache } from 'react'
import { SUPA, KEY } from './config'
const opt={auth:{persistSession:false,autoRefreshToken:false}}
// Public pages: same answer for everyone, refreshed every minute
// If the database is not finished yet, a missing table or function gives an empty list, so the site still opens. Any other error is still an error.
const look=async(u:any,i:any)=>{const r=await fetch(u,{...i,next:{revalidate:60,tags:['public']}});if(r.status!==404&&r.status!==400)return r
  const b=await r.clone().json().catch(()=>null);if(!['PGRST200','PGRST202','PGRST204','PGRST205','42P01','42883','42703'].includes(b?.code)||new Headers(i?.headers).get('accept')?.includes('pgrst.object'))return r
  console.error('DATABASE NOT FINISHED: '+b.message+' Run supabase/finish-database.sql in Supabase.');return new Response('[]',{status:200,headers:{'content-type':'application/json'}})}
export const pub=createClient(SUPA,KEY,{...opt,global:{fetch:look}})
export async function userDb(){const jar=await cookies();return createServerClient(SUPA,KEY,{cookies:{getAll:()=>jar.getAll(),setAll:l=>{try{l.forEach(c=>jar.set(c.name,c.value,c.options))}catch{}}}})}
export const adminDb=()=>process.env.SUPABASE_SECRET_KEY?createClient(SUPA,process.env.SUPABASE_SECRET_KEY,opt):null
// The login is a signed token. getClaims checks the signature and the end time here, and asks Supabase only if it cannot.
export const me=cache(async()=>{const db=await userDb();const {data:c}=await db.auth.getClaims();const k=c?.claims;if(!k?.sub)return null
  const [{data:profile},{data:roles}]=await Promise.all([db.from('profiles').select('*').eq('id',k.sub).maybeSingle(),db.from('user_roles').select('role').eq('user_id',k.sub)])
  const role=roles?.[0]?.role as string|undefined;return {id:k.sub as string,email:(k.email||'') as string,profile,role,db}})
// After login, people go back to the page they wanted (proxy.ts writes its address in x-path)
export async function needUser(next?:string){const u=await me();if(!u)redirect('/login?next='+encodeURIComponent((await headers()).get('x-path')||next||'/dashboard'));return u}
export async function needStaff(admin=false){const u=await needUser('/admin');if(!u.role||(admin&&u.role==='moderator'))redirect('/dashboard');return u}
