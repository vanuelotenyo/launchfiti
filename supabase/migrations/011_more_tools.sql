-- Product updates, visitor sources, blocking, chat reports, chat files, launch reminders and the monthly report
create table public.product_updates(id bigint generated always as identity primary key, product_id uuid not null references public.products on delete cascade, title text not null check (length(title) between 3 and 90), body text not null check (length(body) between 10 and 1500), hidden_at timestamptz, created_at timestamptz not null default now());
create index on public.product_updates(product_id,created_at desc); alter table public.product_updates enable row level security;
revoke all on public.product_updates from anon,authenticated; grant select on public.product_updates to anon,authenticated;
create policy pu_read on public.product_updates for select using ((hidden_at is null and private.is_visible(product_id)) or private.owns(product_id));
create function public.post_update(p_product uuid,p_title text,p_body text) returns void language plpgsql security definer set search_path='' as $$ declare u uuid:=private.need_user(); begin
 if not exists(select 1 from public.products where id=p_product and owner_id=u and status='published') then raise exception 'Only the owner of a live product can do this.'; end if;
 if length(trim(coalesce(p_title,'')))<3 or length(trim(coalesce(p_body,'')))<10 then raise exception 'Please write a title and a few words.'; end if;
 if (select count(*) from public.product_updates where product_id=p_product and created_at>now()-interval '1 day')>=3 then raise exception 'You can post 3 updates a day. Please try again tomorrow.'; end if;
 insert into public.product_updates(product_id,title,body) values(p_product,left(trim(p_title),90),left(trim(p_body),1500)); end $$;
create function public.hide_update(p_id bigint) returns void language plpgsql security definer set search_path='' as $$ begin update public.product_updates set hidden_at=now() where id=p_id and hidden_at is null and (private.owns(product_id) or private.is_staff()); if not found then raise exception 'Update not found.'; end if; end $$;

create table public.product_sources(product_id uuid not null references public.products on delete cascade, day date not null, source text not null check (length(source) between 2 and 60), n int not null default 0, primary key(product_id,day,source));
alter table public.product_sources enable row level security; revoke all on public.product_sources from anon,authenticated;
create function public.track_source(p_product uuid,p_visitor text,p_source text) returns void language plpgsql security definer set search_path='' as $$ declare d date:=(now() at time zone 'Africa/Nairobi')::date; s text:=left(trim(coalesce(p_source,'')),60); begin
 if length(coalesce(p_visitor,''))<8 or length(s)<2 or not private.is_visible(p_product) then return; end if;
 insert into public.product_hits values(p_product,d,'src',left(p_visitor,64)) on conflict do nothing; if not found then return; end if;
 if not exists(select 1 from public.product_sources where product_id=p_product and day=d and source=s) and (select count(*) from public.product_sources where product_id=p_product and day=d)>=40 then s:='Other websites'; end if;
 insert into public.product_sources values(p_product,d,s,1) on conflict(product_id,day,source) do update set n=product_sources.n+1; end $$;
create function public.my_sources(p_days int) returns json language plpgsql stable security definer set search_path='' as $$ declare me uuid:=private.need_user(); d int:=least(greatest(coalesce(p_days,30),7),90); begin
 return (select coalesce(json_agg(x),'[]') from (select h.source as name,sum(h.n) n from public.product_sources h join public.products p on p.id=h.product_id where p.owner_id=me and h.day>(now() at time zone 'Africa/Nairobi')::date-d group by 1 order by 2 desc,1 limit 6) x); end $$;

create table public.blocks(user_id uuid not null references public.profiles on delete cascade, blocked_id uuid not null references public.profiles on delete cascade, active boolean not null default true, created_at timestamptz not null default now(), primary key(user_id,blocked_id), check (user_id<>blocked_id));
create index on public.blocks(blocked_id); alter table public.blocks enable row level security; revoke all on public.blocks from anon,authenticated; grant select on public.blocks to authenticated;
create policy bl_read on public.blocks for select to authenticated using (user_id=(select auth.uid()));
create function private.blocked(a uuid,b uuid) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.blocks where active and ((user_id=a and blocked_id=b) or (user_id=b and blocked_id=a))) $$;
create function private.chat_party(o text) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.offers where id::text=o and auth.uid() in (buyer_id,seller_id)) $$;
create function private.chat_open(o text) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.offers where id::text=o and auth.uid() in (buyer_id,seller_id) and status not in ('rejected','withdrawn','expired','cancelled') and not private.blocked(buyer_id,seller_id)) $$;
create function public.block_person(p_offer uuid,p_on boolean) returns void language plpgsql security definer set search_path='' as $$ declare u uuid:=private.need_user(); o public.offers; begin select * into o from public.offers where id=p_offer and u in (buyer_id,seller_id); if not found then raise exception 'Offer not found.'; end if;
 insert into public.blocks(user_id,blocked_id,active) values(u,case when o.seller_id=u then o.buyer_id else o.seller_id end,p_on) on conflict(user_id,blocked_id) do update set active=excluded.active; end $$;
create function private.guard_chat() returns trigger language plpgsql security definer set search_path='' as $$ declare o public.offers; begin if new.actor_id is null or new.action not in ('offer','message','counter') then return new; end if; select * into o from public.offers where id=new.offer_id; if private.blocked(o.buyer_id,o.seller_id) then raise exception 'You cannot write to this person.'; end if; return new; end $$;
create trigger guard_chat before insert on public.offer_events for each row execute function private.guard_chat();
create function public.report_chat(p_offer uuid,p_reason text) returns void language plpgsql security definer set search_path='' as $$ declare u uuid:=private.need_user(); o public.offers; t text; n text; begin select * into o from public.offers where id=p_offer and u in (buyer_id,seller_id); if not found then raise exception 'Offer not found.'; end if;
 if length(trim(coalesce(p_reason,'')))<10 then raise exception 'Please write a few more words.'; end if;
 if (select count(*) from public.reports where reporter_id=u and created_at>now()-interval '1 day')>=10 then raise exception 'You have sent many reports today. Please try again tomorrow.'; end if;
 select username into n from public.profiles where id=case when o.seller_id=u then o.buyer_id else o.seller_id end;
 select string_agg(case when x.actor_id=u then 'Reporter: ' else 'Other person: ' end||left(x.message,110),e'\n' order by x.id) into t from (select id,actor_id,message from public.offer_events where offer_id=o.id and message is not null order by id desc limit 8) x;
 insert into public.reports(product_id,reporter_id,reason,details) values(o.product_id,u,'Chat report',left('About: '||coalesce(n,'unknown')||e'\n'||trim(left(p_reason,800))||e'\n\nLast messages:\n'||coalesce(t,'None'),2000)); end $$;

alter table public.offer_events add column file_path text, add column file_name text check (length(file_name)<=120);
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('chat','chat',false,5242880,array['image/png','image/jpeg','image/webp','application/pdf']);
create policy chat_ins on storage.objects for insert to authenticated with check (bucket_id='chat' and private.chat_open((storage.foldername(name))[1]));
create policy chat_sel on storage.objects for select to authenticated using (bucket_id='chat' and private.chat_party((storage.foldername(name))[1]));
create function public.send_file(p_offer uuid,p_path text,p_name text,p_message text) returns void language plpgsql security definer set search_path='' as $$ declare u uuid:=private.need_user(); f text:=left(regexp_replace(coalesce(p_name,'file'),'[^[:alnum:] ._()-]','','g'),120); begin
 if p_path !~ ('^'||p_offer::text||'/[0-9a-f-]{36}\.(png|jpg|webp|pdf)$') or not exists(select 1 from storage.objects where bucket_id='chat' and name=p_path) then raise exception 'The file did not arrive. Please try again.'; end if;
 if exists(select 1 from public.offer_events where file_path=p_path) then raise exception 'This file was already sent.'; end if;
 perform public.act_offer(p_offer,'message',null,coalesce(nullif(trim(p_message),''),'Sent a file: '||f));
 update public.offer_events set file_path=p_path,file_name=f where id=(select max(id) from public.offer_events where offer_id=p_offer and actor_id=u and action='message'); end $$;

create table private.sent(key text primary key, at timestamptz not null default now());
create function private.once(k text) returns boolean language plpgsql security definer set search_path='' as $$ begin insert into private.sent(key) values(k) on conflict do nothing; return found; end $$;
create function private.reminders() returns void language plpgsql security definer set search_path='' as $$ declare r record; t timestamp:=now() at time zone 'Africa/Nairobi'; a date:=date_trunc('month',t-interval '1 month')::date; b date:=date_trunc('month',t)::date; begin
 for r in select id,name,slug,owner_id,launch_at from public.products where status='scheduled' and owner_id is not null and launch_at between now() and now()+interval '24 hours' loop
  if private.once('rem:'||r.id||':'||extract(epoch from r.launch_at)::bigint) then perform private.notify(r.owner_id,r.name||' launches soon','Your product goes live on '||to_char(r.launch_at at time zone 'Africa/Nairobi','DD Mon YYYY "at" HH24:MI')||' East Africa Time. Check your page one more time and get your WhatsApp message ready.','/dashboard/products/'||r.id,'rem:'||r.id||':'||extract(epoch from r.launch_at)::bigint); end if; end loop;
 if extract(day from t)<=3 and extract(hour from t) between 8 and 18 then
  for r in select o.owner_id,(select coalesce(sum(h.views),0) from public.product_daily h join public.products p on p.id=h.product_id where p.owner_id=o.owner_id and h.day>=a and h.day<b) v,(select coalesce(sum(h.clicks),0) from public.product_daily h join public.products p on p.id=h.product_id where p.owner_id=o.owner_id and h.day>=a and h.day<b) c,
    (select count(*) from public.votes w join public.products p on p.id=w.product_id where p.owner_id=o.owner_id and w.created_at>=a::timestamp at time zone 'Africa/Nairobi' and w.created_at<b::timestamp at time zone 'Africa/Nairobi') w,
    (select count(*) from public.inquiries i join public.products p on p.id=i.product_id where p.owner_id=o.owner_id and i.created_at>=a::timestamp at time zone 'Africa/Nairobi' and i.created_at<b::timestamp at time zone 'Africa/Nairobi') q
   from (select distinct owner_id from public.products where status in ('published','sold') and owner_id is not null and launched_at<b::timestamp at time zone 'Africa/Nairobi' and not exists(select 1 from private.sent s where s.key='month:'||owner_id||':'||a) limit 200) o loop
   if private.once('month:'||r.owner_id||':'||a) and r.v+r.c+r.w+r.q>0 then perform private.notify(r.owner_id,'Your LaunchFiti report for '||trim(to_char(a,'Month'))||to_char(a,' YYYY'),'Page views: '||r.v||e'\nWebsite visits: '||r.c||e'\nNew votes: '||r.w||e'\nCustomer messages: '||r.q||e'\n\nOpen your dashboard to see more.','/dashboard?days=30','month:'||r.owner_id||':'||a); end if; end loop; end if; end $$;
revoke execute on function public.post_update(uuid,text,text),public.hide_update(bigint),public.track_source(uuid,text,text),public.my_sources(int),public.block_person(uuid,boolean),public.report_chat(uuid,text),public.send_file(uuid,text,text,text) from public,anon;
grant execute on function public.post_update(uuid,text,text),public.hide_update(bigint),public.my_sources(int),public.block_person(uuid,boolean),public.report_chat(uuid,text),public.send_file(uuid,text,text,text) to authenticated; grant execute on function public.track_source(uuid,text,text) to anon,authenticated;
grant execute on function private.chat_open(text),private.chat_party(text) to authenticated;
select cron.schedule('launchfiti-reminders','*/15 * * * *','select private.reminders()');
