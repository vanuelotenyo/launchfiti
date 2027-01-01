-- The chat was taken out. Buyers call, WhatsApp or email the seller, so messages, files, blocking and chat reports are switched off here too.
create or replace function private.guard_chat() returns trigger language plpgsql security definer set search_path='' as $$ begin if new.action='message' then raise exception 'Messages are switched off. Please call, WhatsApp or email.'; end if; return new; end $$;
create or replace function private.chat_open(o text) returns boolean language sql stable security definer set search_path='' as $$ select false $$;
revoke execute on function public.send_file(uuid,text,text,text),public.block_person(uuid,boolean),public.report_chat(uuid,text) from authenticated;
