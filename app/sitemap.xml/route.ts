import { SITE } from '@/lib/config'
export const dynamic='force-dynamic'
export const GET=()=>new Response(`<?xml version="1.0" encoding="UTF-8"?><sitemapindex xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">${['pages','products','categories','founders','articles'].map(t=>`<sitemap><loc>${SITE}/sitemaps/${t}.xml</loc></sitemap>`).join('')}</sitemapindex>`,{headers:{'content-type':'application/xml'}})
