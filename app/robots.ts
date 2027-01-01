import { SITE } from '@/lib/config'
export const dynamic='force-dynamic'
export default function r(){return {rules:{userAgent:'*',allow:'/',disallow:['/dashboard','/admin','/api/','/auth/','/newsletter/confirm','/newsletter/unsubscribe','/*?*sort=','/*?*price=','/*?*county=']},sitemap:SITE+'/sitemap.xml'}}
