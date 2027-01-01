-- The website looks for the LaunchFiti badge on every product's own website once a day, by itself.
alter table public.products add column badge_seen_at timestamptz, add column badge_fails int not null default 0;
-- A badge check is not an edit, so it must not move a product to the top of "Recently updated". Owners cannot set these fields.
do $$ declare d text; begin d:=pg_get_functiondef('private.guard_product()'::regprocedure);
  if position('new.review_count) is distinct from' in d)=0 or position('old.review_count) then old.updated_at' in d)=0 or position('new.badge_checked_at:=old.badge_checked_at;' in d)=0 or position('new.badge_checked_at:=null;' in d)=0 then raise exception 'guard_product changed'; end if;
  d:=replace(d,'new.review_count) is distinct from','new.review_count,new.badge_checked_at,new.badge_seen_at) is distinct from'); d:=replace(d,'old.review_count) then old.updated_at','old.review_count,old.badge_checked_at,old.badge_seen_at) then old.updated_at');
  d:=replace(d,'new.badge_checked_at:=old.badge_checked_at;','new.badge_checked_at:=old.badge_checked_at; new.badge_seen_at:=old.badge_seen_at; new.badge_fails:=old.badge_fails;'); d:=replace(d,'new.badge_checked_at:=null;','new.badge_checked_at:=null; new.badge_seen_at:=null; new.badge_fails:=0;'); execute d; end $$;

-- Takes the next websites to check. Each one is taken once a day.
create function public.take_badge_checks(n int) returns table(id uuid,slug text,website_url text) language sql security definer set search_path='' as $$
  update public.products p set badge_checked_at=clock_timestamp() where p.id in (select x.id from public.products x where x.status='published' and x.website_url is not null and (x.badge_checked_at is null or x.badge_checked_at<now()-interval '24 hours') order by x.badge_checked_at nulls first limit least(n,50) for update skip locked) returning p.id,p.slug,p.website_url $$;
-- found: the link is on the page. missing: the page opened without it. down: the page did not open, so we change nothing.
create function public.save_badge_check(p_id uuid,p_result text) returns void language plpgsql security definer set search_path='' as $$ declare p public.products; on_site boolean; begin
  select * into p from public.products where id=p_id for update; if not found or p_result not in ('found','missing','down') then return; end if;
  if p_result='down' then update public.products set badge_checked_at=clock_timestamp() where id=p_id; return; end if;
  -- Some websites build the page in the browser. There we trust visitors who loaded the badge picture from that website in the last 3 days.
  on_site:=p_result='found' or coalesce(p.badge_seen_at>now()-interval '3 days',false);
  if on_site then update public.products set badge_status='installed',badge_fails=0,badge_checked_at=clock_timestamp() where id=p_id;
    if p.badge_status is distinct from 'installed' then perform private.notify(p.owner_id,'We found your badge','Thank you for showing the LaunchFiti badge on the website of '||p.name||'.','/dashboard/products/'||p.id||'/promote','badge:on:'||p.id||':'||current_date); end if;
  -- One miss can be a slow website. We say it is gone after 2 misses in a row.
  elsif p.badge_status='installed' and p.badge_fails<1 then update public.products set badge_fails=badge_fails+1,badge_checked_at=clock_timestamp() where id=p_id;
  else update public.products set badge_status='missing',badge_fails=badge_fails+1,badge_checked_at=clock_timestamp() where id=p_id;
    if p.badge_status='installed' then perform private.notify(p.owner_id,'Your badge is gone','We could not see the LaunchFiti badge on the website of '||p.name||' any more. You can add it again from your dashboard.','/dashboard/products/'||p.id||'/promote','badge:off:'||p.id||':'||current_date); end if; end if; end $$;
-- A visitor's browser loaded the badge picture from the product's own website.
create function public.badge_seen(p_slug text,p_host text) returns void language plpgsql security definer set search_path='' as $$ declare p public.products; h text:=regexp_replace(lower(p_host),'^www\.',''); begin
  select * into p from public.products where slug=p_slug and status='published'; if not found or length(coalesce(h,''))<4 then return; end if;
  if regexp_replace(lower(split_part(split_part(regexp_replace(p.website_url,'^https?://','','i'),'/',1),':',1)),'^www\.','') is distinct from h then return; end if;
  if p.badge_seen_at>now()-interval '6 hours' then return; end if;
  update public.products set badge_seen_at=now() where id=p.id; if p.badge_status is distinct from 'installed' then perform public.save_badge_check(p.id,'found'); end if; end $$;
revoke execute on function public.take_badge_checks(int),public.save_badge_check(uuid,text),public.badge_seen(text,text) from public,anon,authenticated; grant execute on function public.take_badge_checks(int),public.save_badge_check(uuid,text),public.badge_seen(text,text) to service_role;
