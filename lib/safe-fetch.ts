import 'server-only'
import http from 'node:http'; import https from 'node:https'; import dns from 'node:dns'; import net from 'node:net'
// Fetches a public web page. Refuses private networks, odd ports and big files. The address is checked at connect time, so a name cannot be switched after the check.
const block=new net.BlockList()
for(const [a,b] of [['0.0.0.0',8],['10.0.0.0',8],['100.64.0.0',10],['127.0.0.0',8],['169.254.0.0',16],['172.16.0.0',12],['192.0.0.0',24],['192.0.2.0',24],['192.168.0.0',16],['198.18.0.0',15],['198.51.100.0',24],['203.0.113.0',24],['224.0.0.0',3]] as [string,number][])block.addSubnet(a,b,'ipv4')
block.addSubnet('2000::',3,'ipv6')
const mapped=(ip:string)=>/^::ffff:(\d+\.\d+\.\d+\.\d+)$/i.exec(ip)?.[1]
export const isPublicIp=(ip:string)=>{const m=mapped(ip);if(m)ip=m;if(net.isIPv4(ip))return !block.check(ip,'ipv4');if(!net.isIPv6(ip))return false;return /^[23]/.test(ip)&&block.check(ip,'ipv6')&&!/^(2001:db8|2002|2001:0{0,4}:|64:ff9b)/i.test(ip)}
const lookup:any=(h:string,o:any,cb:any)=>dns.lookup(h,{all:true},(e,list)=>{if(e)return cb(e);if(!list.length||list.some(a=>!isPublicIp(a.address)))return cb(new Error('This address is not allowed.'));o?.all?cb(null,list):cb(null,list[0].address,list[0].family)})
export async function safeFetch(url:string,max=2_000_000,hops=4):Promise<{url:string,type:string,body:Buffer}>{
  let u:URL;try{u=new URL(url)}catch{throw new Error('That link is not correct.')}
  const host=u.hostname.replace(/^\[|\]$/g,'')
  if(!/^https?:$/.test(u.protocol)||u.username||u.port||(net.isIP(host)&&!isPublicIp(host))||!/[.:]/.test(host))throw new Error('This address is not allowed.')
  return new Promise((ok,no)=>{const r=(u.protocol==='https:'?https:http).get(u,{lookup,timeout:8000,headers:{'user-agent':'Mozilla/5.0 (compatible; LaunchFitiBot/1.0)',accept:'text/html,image/*;q=0.9','accept-encoding':'identity'}},res=>{
    const s=res.statusCode||0;if(s>=300&&s<400&&res.headers.location){res.destroy();if(hops<=0)return no(new Error('Too many redirects.'));let n;try{n=new URL(res.headers.location,u).href}catch{return no(new Error('Bad redirect.'))}return safeFetch(n,max,hops-1).then(ok,no)}
    if(s!==200){res.destroy();return no(new Error('The website answered with error '+s+'.'))}
    const c:Buffer[]=[];let n=0;res.on('data',d=>{n+=d.length;if(n>max){r.destroy();no(new Error('The page is too big.'))}else c.push(d)});res.on('end',()=>ok({url:u.href,type:String(res.headers['content-type']||''),body:Buffer.concat(c)}));res.on('error',no)})
    const t=setTimeout(()=>r.destroy(new Error('The website took too long to answer.')),12000);r.on('close',()=>clearTimeout(t));r.on('timeout',()=>r.destroy(new Error('The website took too long to answer.')));r.on('error',e=>no(e))})}
const ent=(s:string)=>s.replace(/&amp;/g,'&').replace(/&quot;/g,'"').replace(/&#0?39;|&apos;|&rsquo;/g,"'").replace(/&lt;/g,'<').replace(/&gt;/g,'>').replace(/&nbsp;/g,' ').replace(/\s+/g,' ').trim()
const attrs=(t:string)=>Object.fromEntries([...t.matchAll(/([\w:-]+)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))/g)].map(m=>[m[1].toLowerCase(),ent(m[2]??m[3]??m[4]??'')]))
export function readMeta(html:string,base:string){const metas=[...html.matchAll(/<meta\b[^>]*>/gi)].map(m=>attrs(m[0])),links=[...html.matchAll(/<link\b[^>]*>/gi)].map(m=>attrs(m[0]))
  const g=(...k:string[])=>{for(const x of k){const m=metas.find(m=>(m.property||m.name||'').toLowerCase()===x&&m.content);if(m)return m.content}return ''},abs=(s?:string)=>{try{return s?new URL(s,base).href:''}catch{return ''}}
  return {site:g('og:site_name'),title:g('og:title')||ent(/<title[^>]*>([^<]*)/i.exec(html)?.[1]||''),description:g('og:description','description','twitter:description'),image:abs(g('og:image','twitter:image')),icon:abs((links.find(l=>/apple-touch-icon/.test(l.rel||''))||links.find(l=>/(^|\s)icon/.test(l.rel||'')&&/png|webp|jpe?g/.test(l.href||'')))?.href)}}
export const hasBadge=(html:string,slug:string,site:string)=>{const h=new URL(site).host.replace(/^www\./,'');return [...html.matchAll(/<a\b[^>]*>/gi)].some(m=>{try{const u=new URL(attrs(m[0]).href);return u.host.replace(/^www\./,'')===h&&u.pathname.replace(/\/$/,'')==='/product/'+slug}catch{return false}})}
