import { pub } from '@/lib/db'
export async function GET(r:Request){const q=(new URL(r.url).searchParams.get('q')||'').trim().slice(0,80);if(q.length<2)return Response.json({products:[],categories:[]});const {data,error}=await pub.rpc('suggest',{q},{get:true});return Response.json(error||!data?{products:[],categories:[]}:data,{headers:{'cache-control':'public, max-age=60'}})}
