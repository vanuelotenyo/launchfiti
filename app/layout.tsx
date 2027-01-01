import './globals.css'
import type { Metadata, Viewport } from 'next'; 
import { headers } from 'next/headers'; import { SITE } from '@/lib/config'; import { turnstileKey } from '@/lib/robot'; import { Top } from '@/components/Top'; import { Fast } from '@/components/Fast'; import { MeProvider } from '@/components/Me'
// Pages are made when someone opens them, never during the build, so a deploy does not need the database. Public answers are still kept for a minute (lib/db.ts).
export const dynamic='force-dynamic'
export const metadata:Metadata={metadataBase:new URL(SITE),title:{default:"LaunchFiti: Kenya's Software Marketplace",template:'%s | LaunchFiti'},description:'Find software for your business, launch your own product or buy an existing digital business in Kenya.',icons:{icon:[{url:'/brand/favicon.svg',type:'image/svg+xml'},{url:'/brand/icon-32.png',sizes:'32x32'}],apple:'/brand/icon-180.png'},manifest:'/manifest.webmanifest',openGraph:{url:'./',siteName:'LaunchFiti',locale:'en_KE',type:'website'},twitter:{card:'summary_large_image'},alternates:{types:{'application/rss+xml':'/rss.xml'}}}
export const viewport:Viewport={themeColor:'#7A13F0'}
export default async function Layout({children}:{children:React.ReactNode}){const nonce=(await headers()).get('x-nonce')||undefined;return <html lang="en-KE" data-ts={turnstileKey()}><head><script defer nonce={nonce} data-site="k97853b7316a9" src="https://www.kiti.co.ke/k.js"/></head><body><MeProvider>{children}</MeProvider><Top/><Fast/></body></html>}
