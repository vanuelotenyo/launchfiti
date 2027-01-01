-- Run this AFTER the website with server_form (016) is live. Before that, the contact, message, newsletter and waitlist forms would stop working.
-- From now on robots cannot send these forms straight to the database with the public key. They must pass the check on the website.
revoke execute on function public.send_inquiry(uuid,text,text,text,text,text,text),public.report_content(uuid,text,text),public.subscribe(text,text[]),public.join_waitlist(uuid,text,text) from public,anon,authenticated;
