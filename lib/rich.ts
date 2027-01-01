import 'server-only'
import sanitize from 'sanitize-html'; import { anchor, md } from './md'; import { MAX, isHtml, paras, plain } from './text'
const BASE=['p','br','h2','h3','h4','strong','em','u','s','ul','ol','li','a','blockquote'],FULL=[...BASE,'img','hr','pre','code','table','thead','tbody','tr','th','td']
const own=process.env.NEXT_PUBLIC_SUPABASE_URL+'/storage/v1/object/public/media/'
// Keeps only safe formatting. full: for staff pages and articles, with pictures and tables.
export const clean=(t:string,full=false)=>sanitize(t,{allowedTags:full?FULL:BASE,allowedAttributes:{a:['href','rel'],img:['src','alt','width','height','loading'],td:['colspan','rowspan'],th:['colspan','rowspan']},allowedSchemes:['http','https','mailto','tel'],allowProtocolRelative:false,
  // Pictures must be ours. The browser blocks the others (next.config.ts).
  exclusiveFilter:f=>f.tag==='img'&&!(f.attribs.src||'').startsWith(own)&&!/^\/(?![/\\])/.test(f.attribs.src||''),
  transformTags:{h1:'h2',h5:'h4',h6:'h4',b:'strong',i:'em',div:'p',a:(n,a)=>{const at:Record<string,string>={};if(a.href)a.href=a.href.replace(/^https?:\/\/(www\.)?launchfiti\.co\.ke(?=\/|$)/,'')||'/';if(a.href)at.href=a.href;if(!/^(\/(?!\/)|#|mailto:|tel:)/.test(a.href||''))at.rel=full?'noopener':'nofollow ugc noopener';return {tagName:n,attribs:at}},img:(n,a)=>({tagName:n,attribs:{src:a.src||'',alt:a.alt||'',loading:'lazy',...(/^\d{1,4}$/.test(a.width||'')?{width:a.width}:{}),...(/^\d{1,4}$/.test(a.height||'')?{height:a.height}:{})}})}}).replace(/<p>(\s|&nbsp;|<br \/>)*<\/p>/g,'').trim()
// For saving: safe text, or a clear message when it is too long
export function take(v:any,k:keyof typeof MAX){const t=String(v||'').trim(),[see,room]=MAX[k],o=isHtml(t)?clean(t,k==='doc'):t,n=plain(o).length;if(n>see||o.length>room)throw new Error(`This text is too long. Use up to ${see.toLocaleString('en-KE')} letters, with less formatting.`);return o}
const heads=(h:string)=>{const used=new Map<string,number>(),list:[string,string][]=[];const html=h.replace(/<h([23])>([\s\S]*?)<\/h\1>/g,(_,n,x)=>{const t=plain('<p>'+x+'</p>');let id=anchor(t)||'part';const k=used.get(id)||0;used.set(id,k+1);if(k)id+='-'+(k+1);if(n==='2')list.push([t,id]);return `<h${n} id="${id}">${x}</h${n}>`});return {html,list}}
// For showing: articles and pages, with links for "In this article"
export const doc=(t:string)=>{const r=heads(clean(isHtml(t)?t:md(t).replace(/ id="[^"]*"/g,''),true));return {toc:r.list,html:r.html.replace(/<table>/g,'<div class="tw"><table>').replace(/<\/table>/g,'</table></div>')}}
// For showing: text written by members
export const rich=(t:any)=>({__html:isHtml(t)?clean(String(t)):paras(String(t||''))})
