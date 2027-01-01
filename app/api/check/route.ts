import { BITS, ticket } from '@/lib/robot'
export const dynamic='force-dynamic'
export const GET=()=>Response.json({t:ticket(),b:BITS},{headers:{'cache-control':'no-store'}})
