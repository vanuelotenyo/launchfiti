-- Tighter security. Safe to run while the older website is still live.
-- 1. Forms that visitors send without an account go through our own server, where the robot check is. Only the server key can call this.
create function public.server_form(p_user uuid,p_form text,p jsonb) returns void language plpgsql security definer set search_path='' as $$ begin
  -- The form functions below read who is logged in from here
  perform set_config('request.jwt.claims',case when p_user is null then '{"role":"anon"}' else json_build_object('sub',p_user,'role','authenticated')::text end,true); perform set_config('request.jwt.claim.sub',coalesce(p_user::text,''),true);
  if p_form='inquiry' then perform public.send_inquiry((p->>'p_product')::uuid,p->>'p_kind',p->>'p_name',p->>'p_email',p->>'p_phone',p->>'p_company',p->>'p_message');
  elsif p_form='report' then perform public.report_content((p->>'p_product')::uuid,p->>'p_reason',p->>'p_details');
  elsif p_form='subscribe' then perform public.subscribe(p->>'p_email',array(select jsonb_array_elements_text(coalesce(p->'p_interests','[]'::jsonb))));
  elsif p_form='waitlist' then perform public.join_waitlist((p->>'p_product')::uuid,p->>'p_email',p->>'p_name');
  else raise exception 'Unknown form.'; end if; end $$;
revoke execute on function public.server_form(uuid,text,jsonb) from public,anon,authenticated; grant execute on function public.server_form(uuid,text,jsonb) to service_role;

-- 2. Hard limits that work even if someone calls the database directly
create function private.slow_down() returns trigger language plpgsql security definer set search_path='' as $$ declare n int; u uuid:=auth.uid(); begin
  if tg_table_name='reviews' then select count(*) into n from public.reviews where user_id=new.user_id and created_at>now()-interval '1 day'; if n>=10 then raise exception 'You have written many reviews today. Please try again tomorrow.'; end if;
  elsif tg_table_name='claims' then select count(*) into n from public.claims where user_id=new.user_id and created_at>now()-interval '1 day'; if n>=5 then raise exception 'You have asked for many products today. Please try again tomorrow.'; end if;
  elsif tg_table_name='subscribers' then select count(*) into n from public.subscribers where created_at>now()-interval '1 hour' and confirmed_at is null; if n>=200 then raise exception 'Please try again in an hour.'; end if;
  elsif tg_table_name='waitlist' then select count(*) into n from public.waitlist where email=new.email and created_at>now()-interval '1 day'; if n>=10 then raise exception 'Please try again tomorrow.'; end if; end if; return new; end $$;
create trigger slow_down before insert on public.reviews for each row execute function private.slow_down(); create trigger slow_down before insert on public.claims for each row execute function private.slow_down();
create trigger slow_down before insert on public.subscribers for each row execute function private.slow_down(); create trigger slow_down before insert on public.waitlist for each row execute function private.slow_down();
create index on public.waitlist(email,created_at); create index on public.subscribers(created_at);
revoke execute on function private.slow_down() from public,anon,authenticated;
-- A member can add up to 150 pictures a day
create function private.can_upload() returns boolean language sql stable security definer set search_path='' as $$ select (select count(*) from storage.objects where bucket_id='media' and name like auth.uid()::text||'/%' and created_at>now()-interval '1 day')<150 $$;
revoke execute on function private.can_upload() from public,anon; grant execute on function private.can_upload() to authenticated;
drop policy media_ins on storage.objects;
create policy media_ins on storage.objects for insert to authenticated with check (bucket_id='media' and (storage.foldername(name))[1]=(select auth.uid())::text and (select private.can_upload()));

-- 3. Private details
-- Owners see people who confirmed, and never the secret code from the email
drop policy wa_read on public.waitlist; create policy wa_read on public.waitlist for select to authenticated using (private.owns(product_id) and confirmed_at is not null);
revoke select on public.waitlist from authenticated; grant select(id,product_id,email,name,confirmed_at,told_at,created_at) on public.waitlist to authenticated;
-- Visitors cannot see a member's email choice
revoke select on public.profiles from anon; grant select(id,username,full_name,bio,company_name,county,website,avatar_url,is_public,created_at,updated_at) on public.profiles to anon;

-- 4. Remove every permission that no rule uses, so one wrong rule later cannot open a table
do $$ declare t record; c text; begin
  for t in select c.relname from pg_class c where c.relnamespace='public'::regnamespace and c.relkind='r' loop foreach c in array array['INSERT','UPDATE','DELETE'] loop
    if not exists(select 1 from pg_policies p where p.schemaname='public' and p.tablename=t.relname and p.cmd in (c,'ALL')) then execute format('revoke %s on public.%I from anon,authenticated',c,t.relname); end if; end loop;
    execute format('revoke truncate,references,trigger on public.%I from anon,authenticated',t.relname); end loop; end $$;
-- New tables start closed
alter default privileges in schema public revoke all on tables from anon,authenticated;
