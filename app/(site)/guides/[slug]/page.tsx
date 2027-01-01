import { Post, postMeta } from '@/components/Posts'
type P={params:Promise<{slug:string}>}; export const generateMetadata=async({params}:P)=>postMeta('guide',(await params).slug)
export default async function Page({params}:P){return <Post kind="guide" slug={(await params).slug}/>}
