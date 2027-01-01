import 'server-only'
import { day } from './config'; import { BUILT } from './pages'
// Titles already on the website, for the duplicate check
export async function titles(db:any,skip:string):Promise<[string,string][]>{const [a,b,c]=await Promise.all([db.from('posts').select('id,title,kind,slug').limit(1000),db.from('pages').select('id,title,slug').limit(1000),db.from('products').select('name,slug').in('status',['published','sold']).limit(1000)]),pg=(b.data||[]) as any[]
  return [...(a.data||[]).filter((x:any)=>x.id!==skip).map((x:any)=>[x.title,`/${x.kind==='guide'?'guides':'blog'}/${x.slug}`]),...pg.filter(x=>x.id!==skip).map(x=>[x.title,'/'+x.slug]),...BUILT.filter(x=>x.slug!==skip&&!pg.some(y=>y.slug===x.slug)).map(x=>[x.title,'/'+x.slug]),...(c.data||[]).map((x:any)=>[x.name,'/product/'+x.slug])] as [string,string][]}
export const local=(at:any)=>at?new Date(new Date(at).getTime()+3*36e5).toISOString().slice(0,16):''
export const state=(p:any)=>p.status==='draft'?{status:'Draft',tone:'',live:false}:new Date(p.publish_at)>new Date()?{status:'Planned for '+day(p.publish_at,true),tone:'feat',live:false}:{status:'Live',tone:'ok',live:true}
// The tabs above the list
export const TABS:[string,string][]=[['all','All'],['live','Live'],['planned','Planned'],['draft','Drafts']]
export function narrow(q:any,s:string,find?:string){const now=new Date().toISOString();if(find)q=q.ilike('title','%'+find.replace(/[%_,()\\]/g,'')+'%');return s==='draft'?q.eq('status','draft'):s==='live'?q.eq('status','published').lte('publish_at',now):s==='planned'?q.eq('status','published').gt('publish_at',now):q}
