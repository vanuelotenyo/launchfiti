import { createServerClient } from '@supabase/ssr'
import { NextResponse, type NextRequest } from 'next/server'
const supa=process.env.NEXT_PUBLIC_SUPABASE_URL!,dev=process.env.NODE_ENV==='development'
// Only scripts with this page's own secret number may run. Code that someone sneaks into a page does nothing.
const csp=(n:string)=>`default-src 'self'; script-src 'self' 'nonce-${n}' https://www.kiti.co.ke https://challenges.cloudflare.com${dev?" 'unsafe-eval'":''}; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob: ${supa} https://i.ytimg.com; font-src 'self'; connect-src 'self' ${supa} https://www.kiti.co.ke; frame-src https://challenges.cloudflare.com https://www.youtube-nocookie.com https://player.vimeo.com; object-src 'none'; frame-ancestors 'none'; base-uri 'self'; form-action 'self' https://checkout.paystack.com`
// Keeps people logged in on account pages. getClaims checks the signed login on this server, so there is no extra trip to Supabase on every click.
export async function proxy(req:NextRequest){const nonce=btoa(crypto.randomUUID()),policy=csp(nonce);req.headers.set('x-nonce',nonce);const q=new URLSearchParams(req.nextUrl.search);q.delete('_rsc');if(req.method==='GET')req.headers.set('x-path',req.nextUrl.pathname+(q.size?'?'+q:''));else req.headers.delete('x-path');req.headers.set('content-security-policy',policy);let res=NextResponse.next({request:req})
  if(/^\/(dashboard|admin|login|register|reset|magic|get-listed\/start)(\/|$)/.test(req.nextUrl.pathname)){const db=createServerClient(supa,process.env.NEXT_PUBLIC_SUPABASE_KEY!,{cookies:{getAll:()=>req.cookies.getAll(),setAll:l=>{l.forEach(c=>req.cookies.set(c.name,c.value));res=NextResponse.next({request:req});l.forEach(c=>res.cookies.set(c.name,c.value,c.options))}}})
    await db.auth.getClaims();res.headers.set('cache-control','private, no-store');res.headers.set('x-robots-tag','noindex')}
  res.headers.set('content-security-policy',policy);return res}
// Every page. Files, pictures and small data addresses do not need it.
export const config={matcher:['/((?!_next/|api/|badge/|brand/|fonts/|listings/|social/|sitemaps/|.*\\.(?:ico|png|jpg|webp|svg|xml|txt|webmanifest|woff2)$).*)']}
