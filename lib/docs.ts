'use server'
// Saving articles and website pages (Admin > Content)
import { revalidatePath } from 'next/cache'; import { me } from './db'; import { fresh, img, msg, s, slugify } from './act'; import { POST_CATS } from './config'; import { TAKEN } from './pages'; import { take } from './rich'; import { plain } from './text'; import { missing } from './ready'
type T='post'|'page'; type Out={ok?:string,error?:string,id?:string}
const ID=/^[0-9a-f-]{36}$/,tab=(t:T)=>t==='page'?'pages':'posts',at=(t:T)=>t==='page'?'/admin/pages':'/admin/posts',eat=(v:string)=>/^\d{4}-\d\d-\d\dT\d\d:\d\d$/.test(v)?v+':00+03:00':null
const boss=async()=>{const u=await me();return u?.role&&u.role!=='moderator'?u:null}
const SHORT='Write at least 200 letters before you publish.'
const faqs=(v:string)=>{try{const l=JSON.parse(v||'[]');return (Array.isArray(l)?l:[]).slice(0,30).map((x:any)=>({q:String(x?.q||'').trim().slice(0,200),a:String(x?.a||'').trim().slice(0,1500)})).filter(x=>x.q&&x.a)}catch{return []}}
export async function saveDoc(f:FormData):Promise<Out>{const u=await boss();if(!u)return {error:'Not allowed.'};const t:T=f.get('type')==='page'?'page':'post',id=s(f,'id');if(id&&!ID.test(id))return {error:'Not found.'}
  const title=s(f,'title',140),slug=slugify(s(f,'slug',90)||title),live=s(f,'status')==='published',least=t==='page'?2:5;if(title.length<least)return {error:'Write a longer title.'};if(slug.length<(t==='page'?2:3))return {error:'Write a longer web address.'}
  if(t==='page'&&TAKEN.includes(slug))return {error:`The website already uses /${slug}. Choose another web address.`}
  let body='';try{body=take(f.get('body'),'doc')}catch(e){return msg(e) as Out}const n=plain(body).trim().length;if(live&&t==='post'&&n<200)return {error:SHORT};if(live&&!n)return {error:'Write something before you publish.'}
  const cat=s(f,'category'),row:any={title,slug,excerpt:s(f,'excerpt',300),body,faqs:faqs(s(f,'faqs',60000)),noindex:!!f.get('noindex'),cover_url:img(s(f,'cover'))||null,status:live?'published':'draft',publish_at:live?(eat(s(f,'publish_at'))||s(f,'was')||new Date().toISOString()):null,seo_title:s(f,'seo_title',70)||null,seo_description:s(f,'seo_description',170)||null,...(t==='post'?{kind:s(f,'kind')==='guide'?'guide':'blog',category:POST_CATS.includes(cat)?cat:POST_CATS[3]}:{})}
  const r=id?await u.db.from(tab(t)).update(row).eq('id',id).select('id').maybeSingle():await u.db.from(tab(t)).insert({...row,author_id:u.id}).select('id').maybeSingle()
  if(r.error)return r.error.code==='23505'?{error:`Another ${t==='page'?'page':'article'} already uses that web address.`}:msg(r.error) as Out;if(!r.data)return {error:'This was deleted. Copy your text before you leave.'}
  fresh();revalidatePath(at(t),'layout');return {id:r.data.id,ok:!live?'Draft saved.':new Date(row.publish_at)>new Date()?'Saved. It goes live at the time you chose.':'Saved. It is on the website.'}}
export async function bulkDocs(type:T,ids:string[],act:string):Promise<Out>{const u=await boss();if(!u)return {error:'Not allowed.'};const t:T=type==='page'?'page':'post',w=(n:number)=>`${n} ${t==='page'?(n===1?'page':'pages'):(n===1?'article':'articles')}`
  if(!Array.isArray(ids)||!ids.length||ids.length>100||!ids.every(x=>typeof x==='string'&&ID.test(x)))return {error:'Choose something first.'};const db=u.db.from(tab(t));let n=0,left=0
  if(act==='delete'){const {data,error}=await db.delete().in('id',ids).select('id');if(error)return msg(error) as Out;n=data?.length||0}
  else if(act==='draft'){const {data,error}=await db.update({status:'draft',publish_at:null}).in('id',ids).select('id');if(error)return msg(error) as Out;n=data?.length||0}
  else if(act==='publish'){const {data:l,error:e}=await db.select('id,body').in('id',ids).eq('status','draft');if(e)return msg(e) as Out;const ok=(l||[]).filter((x:any)=>plain(x.body).trim().length>=(t==='post'?200:1)).map((x:any)=>x.id);left=(l||[]).length-ok.length;if(ok.length){const {data,error}=await u.db.from(tab(t)).update({status:'published',publish_at:new Date().toISOString()}).in('id',ok).select('id');if(error)return msg(error) as Out;n=data?.length||0}}
  else return {error:'Choose what to do.'}
  fresh();revalidatePath(at(t),'layout');const did={delete:'deleted',draft:'moved to drafts',publish:'published'}[act]
  return n||!left?{ok:`${w(n)} ${did}.${left?` ${w(left)} not published, because the text is too short.`:''}`}:{error:`Nothing was published. ${t==='post'?SHORT:'Write something first.'}`}}

// Adds the ready articles. Live ones get times one minute apart, so the list keeps its order.
export async function addReady(_:any,f:FormData):Promise<Out>{const u=await boss();if(!u)return {error:'Not allowed.'};const live=s(f,'how')==='live',l=await missing(u.db);if(!l.length)return {error:'These articles are already here.'}
  const {error}=await u.db.from('posts').insert(l.map((p,i)=>({kind:'blog',slug:p.slug,title:p.title,category:p.category,excerpt:p.excerpt,seo_title:p.seo_title,seo_description:p.seo_description,body:take(p.body,'doc'),faqs:p.faqs,cover_url:img(p.cover_url),author_id:u.id,status:live?'published':'draft',publish_at:live?new Date(Date.now()-(i+1)*6e4).toISOString():null})))
  if(error)return msg(error) as Out;fresh();revalidatePath('/admin/posts');return {ok:live?`${l.length} articles are live.`:`${l.length} drafts added. Read them, then publish.`}}
