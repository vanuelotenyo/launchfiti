import { ticket } from '@/lib/robot'
export const dynamic='force-dynamic'
export const GET=(r:Request)=>Response.json(ticket((r.headers.get('x-forwarded-for')||'').split(',').pop()!.trim()||'x'),{headers:{'cache-control':'no-store'}})
