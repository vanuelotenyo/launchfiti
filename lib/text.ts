// Text written in the editor is saved as HTML. Older text is plain. These helpers work in the browser and on the server.
export const isHtml=(t:any)=>/^\s*<(p|h[1-6]|ul|ol|blockquote|table|img|hr|pre|div)[\s>/]/i.test(String(t||''))
export const esc=(t:string)=>t.replace(/[&<>"']/g,c=>`&#${c.charCodeAt(0)};`)
const ENT:Record<string,string>={amp:'&',lt:'<',gt:'>',quot:'"',apos:"'",nbsp:' '}
// Only the words, for Google, AI tools and counting letters. Never use this to make HTML safe.
export const plain=(t:any)=>{const s=String(t||'');return !isHtml(s)?s:s.replace(/<(br|\/p|\/h\d|\/li|\/tr|\/blockquote)[^>]*>/gi,'\n').replace(/<[^>]*>/g,'').replace(/&(?:#(\d+)|#x([\da-f]+)|(\w+));/gi,(m,d,h,n)=>d||h?String.fromCodePoint(Math.min(0x10ffff,d?+d:parseInt(h,16))):ENT[n.toLowerCase()]??m).replace(/[ \t]+/g,' ').replace(/ ?\n\s*/g,'\n').trim()}
export const paras=(t:string)=>t.replace(/\r/g,'').split(/\n{2,}/).map(x=>x.trim()).filter(Boolean).map(x=>`<p>${esc(x).replace(/\n/g,'<br>')}</p>`).join('')
// Letters a person may type, and the room the formatting may take
export const MAX={doc:[60000,150000],description:[6000,12000],about:[2000,5000],update:[1500,4000]} as const
