import { Post, postMeta } from '@/components/Posts'
type P={params:Promise<{slug:string}>}; export const generateMetadata=async({params}:P)=>postMeta('blog',(await params).slug)
export default async function Page({params}:P){return <Post kind="blog" slug={(await params).slug}/>}
