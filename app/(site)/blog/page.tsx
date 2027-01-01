import { pageNo } from '@/components/Pager'
import { PostList } from '@/components/Posts'
type P={searchParams:Promise<{c?:string,page?:string}>}; export async function generateMetadata({searchParams}:P){return {title:'LaunchFiti Blog',description:'News, founder stories and software tips from Kenya.',alternates:{canonical:'/blog'},robots:(await searchParams).c?{index:false,follow:true}:undefined}}
export default async function Page({searchParams}:P){return <PostList kind="blog" cat={(await searchParams).c} page={pageNo(await searchParams)}/>}
