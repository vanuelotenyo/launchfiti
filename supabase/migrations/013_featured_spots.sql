-- Featured by month, year or for life (3 fixed spots), the review journey, and auctions switched off.
alter table public.products add column featured_spot smallint unique check (featured_spot between 1 and 3), add column feature_days int not null default 0, add column checking_at timestamptz;
alter table public.payments add column spot smallint, add column days int;

-- While someone is on the payment page, their spot is kept for 20 minutes.
create table public.spot_holds(n smallint primary key check (n between 1 and 3), user_id uuid not null references public.profiles on delete cascade, until timestamptz not null);
alter table public.spot_holds enable row level security; revoke all on public.spot_holds from anon,authenticated;

-- Every step of a review, so the owner can look back at it.
create table public.review_steps(id bigint generated always as identity primary key, product_id uuid not null references public.products on delete cascade, step text not null, note text, created_at timestamptz not null default now());
create index on public.review_steps(product_id,created_at); alter table public.review_steps enable row level security;
create policy rs_read on public.review_steps for select to authenticated using ((select private.is_staff()) or exists(select 1 from public.products p where p.id=product_id and p.owner_id=(select auth.uid())));
revoke all on public.review_steps from anon,authenticated; grant select on public.review_steps to authenticated;
create function private.log_step() returns trigger language plpgsql security definer set search_path='' as $$ begin
  if new.owner_id is not null and new.status is distinct from old.status and new.status in ('pending','changes_requested','rejected','scheduled','published','suspended') then insert into public.review_steps(product_id,step,note) values(new.id,new.status::text,new.review_note); end if; return null; end $$;
create trigger log_step after update on public.products for each row execute function private.log_step();

create or replace function private.guard_paid() returns trigger language plpgsql set search_path='' as $$ begin
  if current_user in ('authenticated','anon') then
    if tg_op='INSERT' then new.priority:=false; new.featured_until:=null; new.feature_weeks:=0; new.feature_days:=0; new.featured_spot:=null; new.checking_at:=null;
    else new.priority:=old.priority; new.featured_until:=old.featured_until; new.feature_weeks:=old.feature_weeks; new.feature_days:=old.feature_days; new.featured_spot:=old.featured_spot; new.checking_at:=old.checking_at; end if; end if;
  if tg_op='UPDATE' and new.status='pending' and old.status<>'pending' then new.checking_at:=null; end if;
  if new.status='published' and new.feature_weeks*7+new.feature_days>0 then new.featured_until:=greatest(now(),coalesce(new.featured_until,now()))+make_interval(days=>new.feature_weeks*7+new.feature_days); new.feature_weeks:=0; new.feature_days:=0; new.is_featured:=true; end if; return new; end $$;

-- A staff member opened the product, so the owner sees that the check has started.
create function public.start_check(p_id uuid) returns void language plpgsql security definer set search_path='' as $$ begin if not private.is_staff() then raise exception 'Not allowed.'; end if; update public.products set checking_at=now() where id=p_id and status='pending' and checking_at is null; end $$;
create function public.my_place(p_id uuid) returns int language sql stable security definer set search_path='' as $$ select (select count(*)::int from public.products q where q.status='pending' and q.id<>p.id and (q.priority,coalesce(-extract(epoch from q.submitted_at),0))>(p.priority,coalesce(-extract(epoch from p.submitted_at),0))) from public.products p where p.id=p_id and p.status='pending' and p.owner_id=auth.uid() $$;

-- The 3 lifetime spots, for everyone to see
create function public.spots() returns table(n int,taken boolean,held boolean,product_id uuid) language sql stable security definer set search_path='' as $$ select g::int,p.id is not null,p.id is null and exists(select 1 from public.spot_holds h where h.n=g and h.until>now() and h.user_id is distinct from auth.uid()),case when p.status='published' then p.id end from generate_series(1,3) g left join public.products p on p.featured_spot=g order by g $$;

drop function public.start_payment(uuid,text);
create function public.start_payment(p_product uuid,p_plan text,p_spot int default null) returns json language plpgsql security definer set search_path='' as $$ declare u uuid:=private.need_user(); p record; l public.plans; r text; begin
  select id,name,status,priority,featured_spot into p from public.products where id=p_product and owner_id=u; if not found then raise exception 'Product not found.'; end if;
  if p.status not in ('draft','pending','changes_requested','scheduled','published') then raise exception 'This product cannot be promoted right now.'; end if;
  select * into l from public.plans where slug=p_plan and active and price>0; if not found then raise exception 'This plan is not available.'; end if;
  if l.slug='priority' and (p.priority or p.status in ('published','scheduled')) then raise exception 'This product does not need a faster review.'; end if;
  if l.slug like 'featured%' and p.featured_spot is not null then raise exception 'This product already has a lifetime spot.'; end if;
  if (select count(*) from public.payments where user_id=u and created_at>now()-interval '1 hour')>=10 then raise exception 'Too many tries. Please wait an hour.'; end if;
  if l.slug='featured-life' then
    if p.status<>'published' then raise exception 'Your product must be live before it can take a lifetime spot.'; end if; if p_spot is null or p_spot not between 1 and 3 then raise exception 'Choose one of the 3 spots.'; end if;
    if exists(select 1 from public.products where featured_spot=p_spot) then raise exception 'This spot is already taken. Please choose another one.'; end if;
    delete from public.spot_holds where user_id=u and n<>p_spot;
    insert into public.spot_holds values(p_spot,u,now()+interval '20 minutes') on conflict(n) do update set user_id=excluded.user_id,until=excluded.until where public.spot_holds.until<now() or public.spot_holds.user_id=u;
    if not found then raise exception 'Someone is paying for this spot right now. Choose another one, or try again in 20 minutes.'; end if; end if;
  r:='LF-'||upper(replace(gen_random_uuid()::text,'-','')); insert into public.payments(reference,user_id,product_id,product_name,plan_slug,plan_name,amount,spot,days) values(r,u,p.id,p.name,l.slug,l.name,l.price,case when l.slug='featured-life' then p_spot end,case when l.slug like 'featured%' and l.slug<>'featured-life' then case l.period when 'year' then 365 when 'month' then 30 else 7 end end);
  return json_build_object('reference',r,'amount',l.price,'email',(select email from auth.users where id=u),'plan',l.name,'product',p.name); end $$;

create or replace function public.finish_payment(p_ref text,p_ok boolean,p_subunits bigint,p_currency text,p_channel text) returns text language plpgsql security definer set search_path='' as $$ declare y public.payments; k int; a record; begin
  select * into y from public.payments where reference=p_ref for update; if not found then return 'unknown'; end if; if y.status in ('paid','refunded','wrong_amount') then return y.status; end if;
  if not p_ok then update public.payments set status='failed' where id=y.id; if y.spot is not null then delete from public.spot_holds where n=y.spot and user_id=y.user_id; end if; return 'failed'; end if;
  if p_currency is distinct from y.currency or p_subunits is distinct from round(y.amount*100)::bigint then update public.payments set status='wrong_amount',channel=p_channel,note='Got '||coalesce(p_subunits::text,'?')||' '||coalesce(p_currency,'?') where id=y.id; return 'wrong_amount'; end if;
  update public.payments set status='paid',paid_at=now(),channel=p_channel,receipt_no=nextval('public.receipt_seq') where id=y.id returning * into y;
  if y.plan_slug='boost' then if y.product_id is not null and y.user_id is not null then insert into public.boost_orders(product_id,user_id,payment_id) values(y.product_id,y.user_id,y.id); end if;
  elsif y.plan_slug='featured-life' then lock table public.spot_holds in exclusive mode;
    -- The spot they chose, or the next free one if it was taken while they paid
    select g into k from generate_series(1,3) g where not exists(select 1 from public.products where featured_spot=g) and not exists(select 1 from public.spot_holds h where h.n=g and h.until>now() and h.user_id is distinct from y.user_id) order by (g<>y.spot),g limit 1;
    update public.products set featured_spot=k,is_featured=true,priority=true where id=y.product_id and featured_spot is null and k is not null;
    if found then delete from public.spot_holds where n=k or (n=y.spot and user_id=y.user_id); update public.payments set spot=k where id=y.id;
    else update public.payments set note='No lifetime spot was free. Send this money back.' where id=y.id;
      perform private.notify(y.user_id,'We will send your money back','The lifetime spots were taken before your payment arrived. Our team will refund KSh '||to_char(y.amount,'FM999,999,999')||'.','/dashboard/payments/'||y.reference,'nospot:'||y.reference);
      for a in select user_id from public.user_roles where role::text in ('admin','superadmin') loop perform private.notify(a.user_id,'Refund needed: '||y.product_name,'A lifetime payment arrived but no spot was free. Refund it in Paystack.','/admin/payments','nospot:'||y.reference||':'||a.user_id); end loop; end if;
  else update public.products set priority=true,feature_days=feature_days+case when y.plan_slug like 'featured%' then coalesce(y.days,7) else 0 end where id=y.product_id; end if;
  perform private.notify(y.user_id,'Payment received for '||y.product_name,'We received KSh '||to_char(y.amount,'FM999,999,999')||' for '||y.plan_name||'. Your receipt number is LF'||y.receipt_no||'.','/dashboard/payments/'||y.reference,'pay:'||y.reference); return 'paid'; end $$;

create or replace function public.refund_payment(p_ref text,p_subunits bigint) returns void language plpgsql security definer set search_path='' as $$ declare y public.payments; begin
  select * into y from public.payments where reference=p_ref and status='paid' for update; if not found then return; end if;
  if p_subunits<round(y.amount*100) then update public.payments set note='Part refund: KSh '||(p_subunits/100.0)::numeric(12,2) where id=y.id; return; end if;
  update public.payments set status='refunded' where id=y.id;
  if y.plan_slug='featured-life' then update public.products set featured_spot=null,is_featured=coalesce(featured_until>now(),false) where featured_spot=y.spot and owner_id=y.user_id and y.note is null;
  elsif y.plan_slug like 'featured%' then update public.products set feature_days=case when feature_days>=coalesce(y.days,7) then feature_days-coalesce(y.days,7) else feature_days end,featured_until=case when feature_days>=coalesce(y.days,7) then featured_until else featured_until-make_interval(days=>coalesce(y.days,7)) end where id=y.product_id;
    update public.products set is_featured=featured_spot is not null,featured_until=null where id=y.product_id and featured_until<=now(); end if;
  perform private.notify(y.user_id,'Refund for '||y.product_name,'We sent back KSh '||to_char(y.amount,'FM999,999,999')||'.','/dashboard/payments/'||y.reference,'refund:'||y.reference); end $$;
create or replace function private.end_promotions() returns void language plpgsql security definer set search_path='' as $$ declare r record; begin delete from public.spot_holds where until<now();
  for r in update public.products set is_featured=featured_spot is not null,featured_until=null where featured_until<=now() returning id,name,owner_id loop perform private.notify(r.owner_id,'The Featured time for '||r.name||' has ended','You can take a place again any time.','/dashboard/products/'||r.id||'/boost','promo:'||r.id||':'||current_date); end loop; end $$;

-- The owner of a lifetime spot can put another product of theirs in it. An admin can empty a spot.
create function public.move_spot(p_from uuid,p_to uuid) returns void language plpgsql security definer set search_path='' as $$ declare u uuid:=private.need_user(); k int; begin
  select featured_spot into k from public.products where id=p_from and owner_id=u and featured_spot is not null for update; if not found then raise exception 'You do not have a lifetime spot for this product.'; end if;
  if not exists(select 1 from public.products where id=p_to and owner_id=u and status='published' and featured_spot is null) then raise exception 'Choose one of your live products.'; end if;
  update public.products set featured_spot=null,is_featured=coalesce(featured_until>now(),false) where id=p_from; update public.products set featured_spot=k,is_featured=true where id=p_to; end $$;
create function public.free_spot(p_n int) returns void language plpgsql security definer set search_path='' as $$ begin if not private.is_admin() then raise exception 'Not allowed.'; end if; update public.products set featured_spot=null,is_featured=coalesce(featured_until>now(),false) where featured_spot=p_n; if not found then raise exception 'This spot is already open.'; end if; perform private.log('free_spot','featured',p_n::text); end $$;

-- Review messages open the journey page
do $$ declare d text; begin
  d:=pg_get_functiondef('public.submit_product(uuid,timestamptz)'::regprocedure); if position($q$'/dashboard/products','submit:'$q$ in d)=0 then raise exception 'submit_product changed'; end if; execute replace(d,$q$'/dashboard/products','submit:'$q$,$q$'/dashboard/products/'||p_id||'/status','submit:'$q$);
  d:=pg_get_functiondef('public.moderate_product(uuid,text,text)'::regprocedure); if position($q$else '/dashboard/products' end$q$ in d)=0 then raise exception 'moderate_product changed'; end if; execute replace(d,$q$else '/dashboard/products' end$q$,$q$else '/dashboard/products/'||p_id||'/status' end$q$); end $$;

-- Auctions are off. People make private offers.
revoke execute on function public.start_auction(uuid,numeric,numeric,numeric,int),public.place_bid(uuid,numeric),public.cancel_auction(uuid) from public,anon,authenticated;

revoke execute on function private.log_step(),private.guard_paid(),private.end_promotions() from public,anon,authenticated;
revoke execute on function public.start_check(uuid),public.my_place(uuid),public.start_payment(uuid,text,int),public.move_spot(uuid,uuid),public.free_spot(int),public.spots() from public,anon,authenticated;
grant execute on function public.start_check(uuid),public.my_place(uuid),public.start_payment(uuid,text,int),public.move_spot(uuid,uuid),public.free_spot(int) to authenticated; grant execute on function public.spots() to anon,authenticated;

update public.plans set name='Featured Month',price=2500,period='month',active=true,sort=3,benefits=array['Everything in Priority','30 days on the homepage, the Featured page and our software lists','Takes turns with other featured products, so everyone is seen','The days start when your product goes live'] where slug='featured';
insert into public.plans(slug,name,price,period,benefits,active,sort) values
 ('featured-year','Featured Year',20000,'year',array['Everything in Featured Month','365 days instead of 30','One payment for the whole year'],true,4),
 ('featured-life','Lifetime Spot',30000,'once',array['Everything in Free','Only 3 spots, on the homepage and the Featured page','You choose your spot and it stays yours','It never takes turns with other products','You can change the product in your spot any time'],true,5);
update public.plans set sort=6 where slug='boost';
