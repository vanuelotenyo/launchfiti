import type { NextConfig } from 'next'
const supa=process.env.NEXT_PUBLIC_SUPABASE_URL||'https://dnrudzypkrkmmfeutexe.supabase.co'
const c: NextConfig={
  output:'standalone', poweredByHeader:false, outputFileTracingIncludes:{'/product/*/opengraph-image':['./assets/*']},
  experimental:{serverActions:{bodySizeLimit:'1mb'},staleTimes:{dynamic:30,static:120}},
  async headers(){return [{source:'/:p*',headers:[
    {key:'X-Content-Type-Options',value:'nosniff'},{key:'Referrer-Policy',value:'strict-origin-when-cross-origin'},{key:'X-Frame-Options',value:'DENY'},
    {key:'Permissions-Policy',value:'camera=(), microphone=(), geolocation=()'},{key:'Strict-Transport-Security',value:'max-age=31536000'},
    {key:'Content-Security-Policy',value:`default-src 'self'; script-src 'self' 'unsafe-inline' https://www.kiti.co.ke${process.env.NODE_ENV==='development'?" 'unsafe-eval'":''}; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob: ${supa} https://i.ytimg.com; font-src 'self'; connect-src 'self' ${supa} https://www.kiti.co.ke; frame-src https://www.youtube-nocookie.com https://player.vimeo.com; frame-ancestors 'none'; base-uri 'self'; form-action 'self' https://checkout.paystack.com`}]},
    {source:'/(brand|fonts|listings)/:p*',headers:[{key:'Cache-Control',value:'public, max-age=2592000'}]}]},
  async redirects(){return [{source:'/:p*',has:[{type:'host',value:'launchfiti.co.ke'}],destination:'https://www.launchfiti.co.ke/:p*',permanent:true},{source:'/rankings',destination:'/rankings/weekly',permanent:false},{source:'/login/reset',destination:'/forgot',permanent:false},{source:'/submit',destination:'/dashboard/products/new',permanent:false}]}
}
export default c
