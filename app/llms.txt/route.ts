import { about, plain } from '@/lib/llms'
export const dynamic='force-dynamic'
export async function GET(){return plain(await about(false))}
