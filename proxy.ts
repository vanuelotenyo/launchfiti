import { createServerClient } from '@supabase/ssr'
import { NextResponse, type NextRequest } from 'next/server'
// Keeps people logged in on account pages. getClaims checks the signed login on this server, so there is no extra trip to Supabase on every click.
export async function proxy(req:NextRequest){let res=NextResponse.next({request:req})
  const db=createServerClient(process.env.NEXT_PUBLIC_SUPABASE_URL!,process.env.NEXT_PUBLIC_SUPABASE_KEY!,{cookies:{getAll:()=>req.cookies.getAll(),setAll:l=>{l.forEach(c=>req.cookies.set(c.name,c.value));res=NextResponse.next({request:req});l.forEach(c=>res.cookies.set(c.name,c.value,c.options))}}})
  await db.auth.getClaims();res.headers.set('cache-control','private, no-store');res.headers.set('x-robots-tag','noindex');return res}
export const config={matcher:['/dashboard/:p*','/admin/:p*','/login','/register','/reset','/magic']}
