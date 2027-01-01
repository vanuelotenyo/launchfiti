import { pageNo } from '@/components/Pager'
import { PostList } from '@/components/Posts'
type P={searchParams:Promise<{c?:string,page?:string}>}; export async function generateMetadata({searchParams}:P){return {title:'Business Software Guides for Kenya',description:'Simple guides for choosing POS, WiFi billing, SACCO, school and other software in Kenya.',alternates:{canonical:'/guides'},robots:(await searchParams).c?{index:false,follow:true}:undefined}}
export default async function Page({searchParams}:P){return <PostList kind="guide" cat={(await searchParams).c} page={pageNo(await searchParams)}/>}
