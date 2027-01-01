export const dynamic='force-static'
export const GET=()=>Response.json({name:'LaunchFiti',short_name:'LaunchFiti',start_url:'/',display:'standalone',background_color:'#ffffff',theme_color:'#7A13F0',icons:[192,512].map(n=>({src:`/brand/icon-${n}.png`,sizes:`${n}x${n}`,type:'image/png'}))},{headers:{'content-type':'application/manifest+json'}})
