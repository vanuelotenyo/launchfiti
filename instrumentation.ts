export async function register(){if(process.env.NEXT_RUNTIME==='nodejs'&&process.env.SUPABASE_SECRET_KEY){
  if(process.env.RESEND_API_KEY){const {sendQueue}=await import('./lib/email');setInterval(sendQueue,30000).unref()}
  const {checkBadges}=await import('./lib/badge-check');setTimeout(checkBadges,60000).unref();setInterval(checkBadges,600000).unref()}}
