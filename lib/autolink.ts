// Adds a few helpful links inside text, following Google's link advice (developers.google.com/search/docs/crawling-indexing/links-crawlable):
// real words as the link, no repeated links, no links next to each other, only to pages that help the reader.
export type Aim={path:string,words:string[]}
export type Conf={on:boolean,max:number,rules:{w:string,p:string}[],stop:string[]}
export const conf=(v:any):Conf=>({on:v?.on!==false,max:Math.min(8,Math.max(1,Number(v?.max)||4)),rules:Array.isArray(v?.rules)?v.rules.filter((r:any)=>r?.w&&r?.p):[],stop:Array.isArray(v?.stop)?v.stop:[]})
const esc=(t:string)=>t.replace(/[.*+?^${}()|[\]\\]/g,'\\$&'),dec=(t:string)=>t.replace(/&/g,'&amp;')
export const clean=(p:string)=>p.split(/[?#]/)[0].replace(/\/$/,'')||'/'
const GAP=90
export function autolink(html:string,self:string,aims:Aim[],max:number){const me=clean(self),used=new Set([me,...[...html.matchAll(/<a\b[^>]*href="([^"]+)"/g)].map(m=>clean(m[1].replace(/^https:\/\/www\.launchfiti\.co\.ke/,'')))])
  // About one link for every 60 words, and never more than the limit
  const words=html.replace(/<[^>]+>/g,' ').split(/\s+/).filter(Boolean).length,lim=Math.min(max,Math.ceil(words/60));if(!lim)return html
  const by=new Map<string,string>();for(const a of aims)for(const w of a.words){const k=dec(w).toLowerCase();if(k.length>2&&!by.has(k))by.set(k,a.path)}if(!by.size)return html
  const re=new RegExp('(?<![\\p{L}\\p{N}&/@.-])('+[...by.keys()].sort((a,b)=>b.length-a.length).map(esc).join('|')+')(?![\\p{L}\\p{N}@/]|-\\p{L}|\\.\\p{L})','giu');let n=0,far=GAP,skip=0,inside=0
  return html.split(/(<[^>]+>)/).map(t=>{if(t[0]==='<'){const m=/^<(\/?)([a-z0-9]+)/i.exec(t);if(m&&!/\/>$/.test(t)){const g=m[2].toLowerCase(),d=m[1]?-1:1;if(/^(a|h[1-6]|pre|code|th|button|summary)$/.test(g)){skip+=d;if(g==='a')far=0}if(/^(p|li|td|blockquote)$/.test(g))inside+=d}return t}
    if(!t)return t;if(skip>0||inside<1||n>=lim){far+=t.length;return t}let at=0,out='';re.lastIndex=0;for(let m;(m=re.exec(t));){const p=by.get(m[1].toLowerCase());if(!p||used.has(clean(p))||n>=lim||far+(m.index-at)<GAP)continue;out+=t.slice(at,m.index)+`<a href="${p.replace(/&/g,'&amp;').replace(/"/g,'&quot;')}">${m[1]}</a>`;at=m.index+m[1].length;used.add(clean(p));n++;far=0}
    far+=t.length-at;return out+t.slice(at)}).join('')}
