import 'server-only'
import { adminDb } from './db'; import { hasBadge, safeFetch } from './safe-fetch'; import { SITE } from './config'
// Opens the product's website and looks for a link to its LaunchFiti page. It can be in the footer or anywhere else on the first page.
export async function lookFor(url:string,slug:string):Promise<'found'|'missing'|'down'>{try{const p=await safeFetch(url);return hasBadge(p.body.toString('utf8'),slug,SITE)?'found':'missing'}catch{return 'down'}}
let busy=false
// Runs every 10 minutes (instrumentation.ts). The database hands out websites that were not checked today.
export async function checkBadges(n=12):Promise<number>{const db=adminDb();if(busy||!db)return 0;busy=true;let done=0;try{const {data,error}=await db.rpc('take_badge_checks',{n});if(error)throw error;const l=[...((data||[]) as any[])];await Promise.all([0,1,2,3].map(async()=>{for(let p=l.shift();p;p=l.shift()){await db.rpc('save_badge_check',{p_id:p.id,p_result:await lookFor(p.website_url,p.slug)});done++}}))}catch(e:any){console.error('Badge check:',e.message)}finally{busy=false}return done}
const last=new Map<string,number>()
// The badge picture was loaded from another website
export function badgeSeen(slug:string,ref:string|null){if(!ref)return;let h='';try{h=new URL(ref).hostname}catch{return}if(h===new URL(SITE).hostname)return;const k=slug+h;if((last.get(k)||0)>Date.now()-36e5)return;if(last.size>5000)last.clear();last.set(k,Date.now());void adminDb()?.rpc('badge_seen',{p_slug:slug,p_host:h}).then(()=>{},()=>{})}
