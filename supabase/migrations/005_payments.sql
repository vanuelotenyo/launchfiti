-- Paystack payments. Only the website server can mark a payment as paid, after checking it with Paystack.
alter table public.products add column priority boolean not null default false, add column featured_until timestamptz, add column feature_weeks int not null default 0;
create table public.payments(id uuid primary key default gen_random_uuid(), reference text unique not null, user_id uuid references public.profiles on delete set null, product_id uuid references public.products on delete set null, product_name text not null, plan_slug text not null, plan_name text not null, amount numeric(12,2) not null check (amount>0), currency text not null default 'KES',
  status text not null default 'pending' check (status in ('pending','paid','failed','wrong_amount','refunded')), channel text, paid_at timestamptz, receipt_no bigint unique, note text, created_at timestamptz not null default now());
create index on public.payments(user_id,created_at desc); create index on public.payments(product_id); create sequence public.receipt_seq start 1001;
alter table public.payments enable row level security;
create policy pay_read on public.payments for select to authenticated using (user_id=(select auth.uid()) or (select private.is_admin()));
revoke all on public.payments from anon,authenticated; grant select on public.payments to authenticated; grant all on public.payments to service_role;
revoke all on sequence public.receipt_seq from anon,authenticated;

-- Owners can never give themselves paid places. A paid week starts when the product is live.
create function private.guard_paid() returns trigger language plpgsql set search_path='' as $$ begin
  if current_user in ('authenticated','anon') then if tg_op='INSERT' then new.priority:=false; new.featured_until:=null; new.feature_weeks:=0; else new.priority:=old.priority; new.featured_until:=old.featured_until; new.feature_weeks:=old.feature_weeks; end if; end if;
  if new.status='published' and new.feature_weeks>0 then new.featured_until:=greatest(now(),coalesce(new.featured_until,now()))+make_interval(weeks=>new.feature_weeks); new.feature_weeks:=0; new.is_featured:=true; end if; return new; end $$;
create trigger guard_zpaid before insert or update on public.products for each row execute function private.guard_paid();

create function public.start_payment(p_product uuid,p_plan text) returns json language plpgsql security definer set search_path='' as $$ declare u uuid:=private.need_user(); p record; l public.plans; r text; begin
  select id,name,status,priority into p from public.products where id=p_product and owner_id=u; if not found then raise exception 'Product not found.'; end if;
  if p.status not in ('draft','pending','changes_requested','scheduled','published') then raise exception 'This product cannot be promoted right now.'; end if;
  select * into l from public.plans where slug=p_plan and active and price>0; if not found then raise exception 'This plan is not available.'; end if;
  if l.slug='priority' and (p.priority or p.status in ('published','scheduled')) then raise exception 'This product does not need a faster review.'; end if;
  if (select count(*) from public.payments where user_id=u and created_at>now()-interval '1 hour')>=10 then raise exception 'Too many tries. Please wait an hour.'; end if;
  r:='LF-'||upper(replace(gen_random_uuid()::text,'-','')); insert into public.payments(reference,user_id,product_id,product_name,plan_slug,plan_name,amount) values(r,u,p.id,p.name,l.slug,l.name,l.price);
  return json_build_object('reference',r,'amount',l.price,'email',(select email from auth.users where id=u),'plan',l.name,'product',p.name); end $$;
create function public.finish_payment(p_ref text,p_ok boolean,p_subunits bigint,p_currency text,p_channel text) returns text language plpgsql security definer set search_path='' as $$ declare y public.payments; begin
  select * into y from public.payments where reference=p_ref for update; if not found then return 'unknown'; end if; if y.status in ('paid','refunded','wrong_amount') then return y.status; end if;
  if not p_ok then update public.payments set status='failed' where id=y.id; return 'failed'; end if;
  if p_currency is distinct from y.currency or p_subunits is distinct from round(y.amount*100)::bigint then update public.payments set status='wrong_amount',channel=p_channel,note='Got '||coalesce(p_subunits::text,'?')||' '||coalesce(p_currency,'?') where id=y.id; return 'wrong_amount'; end if;
  update public.payments set status='paid',paid_at=now(),channel=p_channel,receipt_no=nextval('public.receipt_seq') where id=y.id returning * into y;
  update public.products set priority=true, feature_weeks=feature_weeks+case when y.plan_slug='featured' then 1 else 0 end where id=y.product_id;
  perform private.notify(y.user_id,'Payment received for '||y.product_name,'We received KSh '||to_char(y.amount,'FM999,999,999')||' for '||y.plan_name||'. Your receipt number is LF'||y.receipt_no||'.','/dashboard/payments/'||y.reference,'pay:'||y.reference); return 'paid'; end $$;
create function public.refund_payment(p_ref text,p_subunits bigint) returns void language plpgsql security definer set search_path='' as $$ declare y public.payments; begin
  select * into y from public.payments where reference=p_ref and status='paid' for update; if not found then return; end if;
  if p_subunits<round(y.amount*100) then update public.payments set note='Part refund: KSh '||(p_subunits/100.0)::numeric(12,2) where id=y.id; return; end if;
  update public.payments set status='refunded' where id=y.id;
  if y.plan_slug='featured' then update public.products set feature_weeks=greatest(feature_weeks-1,0),featured_until=case when feature_weeks>0 then featured_until else featured_until-interval '1 week' end where id=y.product_id; update public.products set is_featured=false where id=y.product_id and featured_until<=now(); end if;
  perform private.notify(y.user_id,'Refund for '||y.product_name,'We sent back KSh '||to_char(y.amount,'FM999,999,999')||'.','/dashboard/payments/'||y.reference,'refund:'||y.reference); end $$;
create function private.end_promotions() returns void language plpgsql security definer set search_path='' as $$ declare r record; begin
  for r in update public.products set is_featured=false,featured_until=null where featured_until<=now() returning id,name,owner_id loop perform private.notify(r.owner_id,'The Featured week for '||r.name||' has ended','You can book another week from My Products.','/dashboard/products/'||r.id||'/boost','promo:'||r.id||':'||current_date); end loop; end $$;
revoke execute on function public.start_payment(uuid,text),public.finish_payment(text,boolean,bigint,text,text),public.refund_payment(text,bigint) from public,anon,authenticated;
revoke execute on function private.guard_paid(),private.end_promotions() from public,anon,authenticated;
grant execute on function public.start_payment(uuid,text) to authenticated; grant execute on function public.finish_payment(text,boolean,bigint,text,text),public.refund_payment(text,bigint) to service_role;
update public.plans set active=true,benefits=array['Everything in Free','Your product goes to the front of the review line'] where slug='priority';
update public.plans set active=true,benefits=array['Everything in Priority','7 days in the Featured box on the homepage','The week starts when your product goes live'] where slug='featured';
select cron.schedule('launchfiti-promotions','*/5 * * * *','select private.end_promotions()');
