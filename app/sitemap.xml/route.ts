import { SITE } from '@/lib/config'
export const dynamic='force-dynamic'
export const GET=()=>new Response(`<?xml version="1.0" encoding="UTF-8"?>\n<sitemapindex xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${['pages','products','categories','marketplace','tools','articles','companies','founders'].map(t=>`<sitemap><loc>${SITE}/sitemaps/${t}.xml</loc></sitemap>`).join('\n')}\n</sitemapindex>`,{headers:{'content-type':'application/xml; charset=utf-8'}})
