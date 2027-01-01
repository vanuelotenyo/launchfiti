import 'server-only'
import one from '@/content/posts-1.json'
// Articles that are written and wait in the code. Staff add them from Admin, Blog and guides.
export const READY=one as {slug:string,title:string,category:string,excerpt:string,seo_title:string,seo_description:string,body:string,faqs:{q:string,a:string}[],cover_url:string}[]
export async function missing(db:any){const {data}=await db.from('posts').select('slug').in('slug',READY.map(p=>p.slug));const has=new Set((data||[]).map((x:any)=>x.slug));return READY.filter(p=>!has.has(p.slug))}
