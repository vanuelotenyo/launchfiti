import 'server-only'
import { adminDb, me, userDb } from './db'
// Visitors' forms go to the database with the server key, so robots cannot skip the website and send them straight to Supabase (016_security.sql, 017_lock_forms.sql).
const OLD={inquiry:'send_inquiry',report:'report_content',subscribe:'subscribe',waitlist:'join_waitlist'} as const
export async function sendForm(form:keyof typeof OLD,p:Record<string,any>){const a=adminDb();if(a){const r=await a.rpc('server_form',{p_user:(await me())?.id||null,p_form:form,p});if(r.error?.code!=='PGRST202')return r}
  // Only until 016_security.sql is in the database
  return (await userDb()).rpc(OLD[form],p)}
