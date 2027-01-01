import { redirect } from 'next/navigation'; import { createClient } from '@supabase/supabase-js'; import { KEY, SUPA } from '@/lib/config'
const q=(r:Request)=>{const p=new URL(r.url).searchParams,ok=(x:string|null)=>/^[0-9a-f-]{36}$/.test(x||'')?x:null;return {t:ok(p.get('token')),n:ok(p.get('n'))}}
export async function POST(r:Request){const {t,n}=q(r);if(!t)return new Response('Bad link',{status:400});const {error}=await createClient(SUPA,KEY,{auth:{persistSession:false}}).rpc('leave_news',{p_token:t,p_news:n});return new Response(error?'Try again':'ok',{status:error?500:200})}
export async function GET(r:Request){const {t,n}=q(r);redirect(`/newsletter/unsubscribe?token=${t||''}&n=${n||''}`)}
