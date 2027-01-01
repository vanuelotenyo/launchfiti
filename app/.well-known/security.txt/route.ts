import { SITE } from '@/lib/config'; import { plain } from '@/lib/llms'
export const dynamic='force-dynamic'
export const GET=()=>plain(`Contact: ${SITE}/contact\nExpires: ${new Date(Date.now()+180*864e5).toISOString().slice(0,10)}T00:00:00.000Z\nPreferred-Languages: en, sw\nCanonical: ${SITE}/.well-known/security.txt\n`)
