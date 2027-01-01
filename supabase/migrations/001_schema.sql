-- LaunchFiti core schema. Every table has row level security.
create extension if not exists pg_trgm with schema extensions;
create extension if not exists unaccent with schema extensions;
create schema if not exists private;
grant usage on schema private to anon, authenticated, service_role;

create type public.product_status as enum ('draft','pending','changes_requested','scheduled','published','rejected','unpublished','suspended','archived','sold');
create type public.app_role as enum ('moderator','admin','superadmin');
create type public.offer_status as enum ('pending','viewed','discussion','counteroffer','accepted','rejected','withdrawn','expired','due_diligence','completed','cancelled');

create table public.profiles(
  id uuid primary key references auth.users on delete cascade,
  username text unique not null check (username ~ '^[a-z0-9-]{3,40}$'),
  full_name text not null default '' check (length(full_name)<=80),
  bio text check (length(bio)<=600), company_name text check (length(company_name)<=100), county text check (length(county)<=40),
  website text check (website is null or website ~ '^https?://'), avatar_url text check (avatar_url is null or avatar_url ~ '^(https://|/)'),
  is_public boolean not null default true, email_updates boolean not null default true,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now());
create table public.user_roles(user_id uuid references auth.users on delete cascade, role public.app_role not null, created_at timestamptz not null default now(), primary key(user_id,role));

create function private.is_staff() returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.user_roles where user_id=auth.uid()) $$;
create function private.is_admin() returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.user_roles where user_id=auth.uid() and role in ('admin','superadmin')) $$;
create function private.is_super() returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.user_roles where user_id=auth.uid() and role='superadmin') $$;

create table public.categories(
  id int generated always as identity primary key, parent_id int references public.categories on delete restrict,
  name text not null, slug text unique not null check (slug ~ '^[a-z0-9-]+$'), description text, sort int not null default 0,
  is_popular boolean not null default false, archived boolean not null default false, merged_into int references public.categories,
  created_at timestamptz not null default now());
create index on public.categories(parent_id);

create table public.products(
  id uuid primary key default gen_random_uuid(), owner_id uuid references public.profiles(id) on delete set null,
  slug text unique not null check (slug ~ '^[a-z0-9-]{2,80}$'), name text not null check (length(name) between 2 and 60),
  tagline text not null default '' check (length(tagline)<=100), description text not null default '' check (length(description)<=6000),
  product_type text not null default 'Web application', website_url text check (website_url is null or website_url ~ '^https?://'),
  demo_url text check (demo_url is null or demo_url ~ '^https?://'), video_url text check (video_url is null or video_url ~ '^https://'), repo_url text check (repo_url is null or repo_url ~ '^https://'),
  logo_url text check (logo_url is null or logo_url ~ '^(https://|/)'), cover_url text check (cover_url is null or cover_url ~ '^(https://|/)'), screenshots text[] not null default '{}' check (cardinality(screenshots)<=8),
  features text[] not null default '{}', target_customers text, integrations text[] not null default '{}', attributes text[] not null default '{}',
  pricing_model text not null default 'Contact for price', starting_price numeric(12,2) check (starting_price>=0), price_period text check (price_period in ('month','year','once')),
  pricing_plans jsonb not null default '[]', free_trial boolean not null default false, faqs jsonb not null default '[]', purposes text[] not null default '{}',
  company_name text, county text, founder_name text,
  status public.product_status not null default 'draft', launch_at timestamptz, launched_at timestamptz, submitted_at timestamptz, review_note text, edited_since_review boolean not null default false,
  is_featured boolean not null default false, verified_owner boolean not null default false, source_url text,
  vote_count int not null default 0, save_count int not null default 0, view_count int not null default 0, click_count int not null default 0,
  review_count int not null default 0, rating_avg numeric(3,2), comment_count int not null default 0, trend_score numeric not null default 0,
  badge_status text, badge_checked_at timestamptz,
  category_text text not null default '', search tsvector,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now());
create index on public.products(status, launched_at desc); create index on public.products(owner_id); create index on public.products using gin(search);
create index on public.products using gin(name extensions.gin_trgm_ops); create index on public.products using gin(attributes);
create table public.product_categories(product_id uuid references public.products on delete cascade, category_id int references public.categories on delete cascade, is_main boolean not null default false, primary key(product_id,category_id));
create index on public.product_categories(category_id); create unique index on public.product_categories(product_id) where is_main;

create table public.listings(
  product_id uuid primary key references public.products on delete cascade, asking_price numeric(14,2) not null check (asking_price>0), negotiable boolean not null default true,
  reason text check (length(reason)<=1000), assets text check (length(assets)<=1000), source_code boolean not null default false, domain_included boolean not null default false,
  transfer_notes text check (length(transfer_notes)<=1000), support_notes text check (length(support_notes)<=1000), business_started date,
  show_financials boolean not null default false, revenue_status text not null default 'unverified' check (revenue_status in ('unverified','self_reported','manual','provider')), revenue_checked_at timestamptz,
  is_active boolean not null default true, sold_at timestamptz, created_at timestamptz not null default now(), updated_at timestamptz not null default now());
create table public.listing_financials(product_id uuid primary key references public.listings on delete cascade,
  monthly_revenue numeric(14,2) check (monthly_revenue>=0), monthly_profit numeric(14,2), monthly_expenses numeric(14,2) check (monthly_expenses>=0), customers int check (customers>=0), updated_at timestamptz not null default now());
create table public.listing_private(product_id uuid primary key references public.listings on delete cascade, min_offer numeric(14,2) check (min_offer>=0));

create table public.votes(user_id uuid references public.profiles on delete cascade, product_id uuid references public.products on delete cascade, created_at timestamptz not null default now(), primary key(user_id,product_id));
create index on public.votes(product_id, created_at);
create table public.vote_log(id bigint generated always as identity primary key, user_id uuid, product_id uuid, action text not null, created_at timestamptz not null default now());
create index on public.vote_log(user_id, created_at);
create table public.bookmarks(user_id uuid references public.profiles on delete cascade, product_id uuid references public.products on delete cascade, created_at timestamptz not null default now(), primary key(user_id,product_id));
create index on public.bookmarks(product_id);
create table public.comments(id bigint generated always as identity primary key, product_id uuid not null references public.products on delete cascade, user_id uuid not null references public.profiles on delete cascade,
  parent_id bigint references public.comments on delete cascade, body text not null check (length(body) between 2 and 2000), hidden boolean not null default false, created_at timestamptz not null default now());
create index on public.comments(product_id, created_at); create index on public.comments(user_id); create index on public.comments(parent_id);
create table public.reviews(id bigint generated always as identity primary key, product_id uuid not null references public.products on delete cascade, user_id uuid not null references public.profiles on delete cascade,
  rating int not null check (rating between 1 and 5), body text not null check (length(body) between 10 and 2000), hidden boolean not null default false, created_at timestamptz not null default now(), unique(product_id,user_id));
create index on public.reviews(user_id);

create table public.inquiries(id uuid primary key default gen_random_uuid(), product_id uuid not null references public.products on delete cascade, sender_id uuid references public.profiles on delete set null,
  kind text not null check (kind in ('general','demo','quote','feature','licence','integration','technical','acquisition','invest')), name text not null check (length(name) between 2 and 80), email text not null check (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  phone text check (length(phone)<=20), company text check (length(company)<=100), message text not null check (length(message) between 10 and 3000),
  status text not null default 'new' check (status in ('new','contacted','resolved','archived')), owner_reply text, replied_at timestamptz, created_at timestamptz not null default now());
create index on public.inquiries(product_id, created_at desc); create index on public.inquiries(sender_id);

create table public.offers(id uuid primary key default gen_random_uuid(), product_id uuid not null references public.products on delete cascade, buyer_id uuid not null references public.profiles on delete cascade, seller_id uuid not null references public.profiles on delete cascade,
  amount numeric(14,2) not null check (amount>0), amount_by uuid not null, status public.offer_status not null default 'pending', timeline text, buyer_background text check (length(buyer_background)<=1000), phone text check (length(phone)<=20),
  buyer_seen_at timestamptz, seller_seen_at timestamptz, created_at timestamptz not null default now(), updated_at timestamptz not null default now());
create index on public.offers(product_id); create index on public.offers(buyer_id); create index on public.offers(seller_id);
create unique index one_open_offer on public.offers(product_id,buyer_id) where status not in ('rejected','withdrawn','expired','completed','cancelled');
create table public.offer_events(id bigint generated always as identity primary key, offer_id uuid not null references public.offers on delete cascade, actor_id uuid references public.profiles on delete set null, action text not null, amount numeric(14,2), message text check (length(message)<=3000), created_at timestamptz not null default now());
create index on public.offer_events(offer_id, created_at);

create table public.notifications(id bigint generated always as identity primary key, user_id uuid not null references public.profiles on delete cascade, title text not null, body text, link text, read_at timestamptz, created_at timestamptz not null default now());
create index on public.notifications(user_id, created_at desc);
create table public.claims(id bigint generated always as identity primary key, product_id uuid not null references public.products on delete cascade, user_id uuid not null references public.profiles on delete cascade, work_email text, proof text not null check (length(proof) between 10 and 2000), status text not null default 'pending' check (status in ('pending','approved','rejected')), note text, created_at timestamptz not null default now(), unique(product_id,user_id));
create index on public.claims(user_id);
create table public.reports(id bigint generated always as identity primary key, product_id uuid references public.products on delete cascade, reporter_id uuid references public.profiles on delete set null, reason text not null, details text check (length(details)<=2000), status text not null default 'open' check (status in ('open','closed')), created_at timestamptz not null default now());
create index on public.reports(product_id); create index on public.reports(reporter_id);
create table public.awards(id bigint generated always as identity primary key, kind text not null check (kind in ('day','week','month','year')), period_start date not null, rank int not null check (rank between 1 and 5), product_id uuid not null references public.products on delete cascade, votes int not null, created_at timestamptz not null default now(), unique(kind,period_start,rank));
create index on public.awards(product_id);
create table public.product_daily(product_id uuid references public.products on delete cascade, day date, views int not null default 0, clicks int not null default 0, badge_visits int not null default 0, primary key(product_id,day));
create table public.product_hits(product_id uuid, day date, kind text, visitor text, primary key(product_id,day,kind,visitor));
create table public.subscribers(id uuid primary key default gen_random_uuid(), email text unique not null check (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$' and length(email)<=200), interests text[] not null default '{}', token uuid not null unique default gen_random_uuid(), confirmed_at timestamptz, unsubscribed_at timestamptz, last_sent_at timestamptz, created_at timestamptz not null default now());
create table public.email_outbox(id bigint generated always as identity primary key, to_email text not null, subject text not null, body text not null, link text, link_label text, dedupe_key text unique, status text not null default 'queued' check (status in ('queued','sending','sent','failed')), attempts int not null default 0, last_error text, next_try_at timestamptz not null default now(), sent_at timestamptz, created_at timestamptz not null default now());
create index on public.email_outbox(status,next_try_at);
create table public.settings(key text primary key, value jsonb not null, updated_at timestamptz not null default now());
create table public.plans(slug text primary key, name text not null, price numeric(10,2) not null check (price>=0), period text not null default 'once', benefits text[] not null default '{}', active boolean not null default false, sort int not null default 0);
create table public.search_synonyms(id int generated always as identity primary key, phrase text unique not null, category_slug text not null);
create table public.audit_log(id bigint generated always as identity primary key, actor_id uuid, action text not null, entity text, entity_id text, reason text, created_at timestamptz not null default now());
create index on public.audit_log(created_at desc);

do $$ declare t text; begin for t in select tablename from pg_tables where schemaname='public' loop execute format('alter table public.%I enable row level security',t); end loop; end $$;

-- Helpers
create function private.visible(s public.product_status) returns boolean language sql immutable set search_path='' as $$ select s in ('published','sold') $$;
create function private.owns(p uuid) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.products where id=p and owner_id=auth.uid()) $$;
create function private.is_visible(p uuid) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.products where id=p and status in ('published','sold')) $$;

-- Policies
create policy p_read on public.profiles for select using (is_public or id=(select auth.uid()) or (select private.is_staff()));
create policy p_upd on public.profiles for update to authenticated using (id=(select auth.uid())) with check (id=(select auth.uid()));
create policy r_read on public.user_roles for select to authenticated using (user_id=(select auth.uid()) or (select private.is_staff()));
create policy r_ins on public.user_roles for insert to authenticated with check ((select private.is_super()));
create policy r_del on public.user_roles for delete to authenticated using ((select private.is_super()) and user_id<>(select auth.uid()));
create policy c_read on public.categories for select using (true);
create policy c_ins on public.categories for insert to authenticated with check ((select private.is_admin()));
create policy c_upd on public.categories for update to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy pr_read on public.products for select using (status in ('published','sold') or owner_id=(select auth.uid()) or (select private.is_staff()));
create policy pr_ins on public.products for insert to authenticated with check (owner_id=(select auth.uid()) or (select private.is_staff()));
create policy pr_upd on public.products for update to authenticated using (owner_id=(select auth.uid()) or (select private.is_staff())) with check (owner_id=(select auth.uid()) or (select private.is_staff()));
create policy pr_del on public.products for delete to authenticated using (owner_id=(select auth.uid()) and status='draft');
create policy pc_read on public.product_categories for select using (private.is_visible(product_id) or private.owns(product_id) or (select private.is_staff()));
create policy pc_ins on public.product_categories for insert to authenticated with check (private.owns(product_id) or (select private.is_staff()));
create policy pc_del on public.product_categories for delete to authenticated using (private.owns(product_id) or (select private.is_staff()));
create policy l_read on public.listings for select using (private.is_visible(product_id) or private.owns(product_id) or (select private.is_staff()));
create policy l_ins on public.listings for insert to authenticated with check (private.owns(product_id));
create policy l_upd on public.listings for update to authenticated using (private.owns(product_id) or (select private.is_staff())) with check (private.owns(product_id) or (select private.is_staff()));
create policy lf_read on public.listing_financials for select using (private.owns(product_id) or (select private.is_staff()) or (private.is_visible(product_id) and exists(select 1 from public.listings l where l.product_id=listing_financials.product_id and l.show_financials)));
create policy lf_ins on public.listing_financials for insert to authenticated with check (private.owns(product_id));
create policy lf_upd on public.listing_financials for update to authenticated using (private.owns(product_id)) with check (private.owns(product_id));
create policy lp_all on public.listing_private for all to authenticated using (private.owns(product_id)) with check (private.owns(product_id));
create policy v_read on public.votes for select to authenticated using (user_id=(select auth.uid()) or (select private.is_staff()));
create policy vl_read on public.vote_log for select to authenticated using ((select private.is_staff()));
create policy b_read on public.bookmarks for select to authenticated using (user_id=(select auth.uid()));
create policy co_read on public.comments for select using (not hidden and private.is_visible(product_id) or user_id=(select auth.uid()) or (select private.is_staff()));
create policy co_del on public.comments for delete to authenticated using (user_id=(select auth.uid()));
create policy re_read on public.reviews for select using (not hidden and private.is_visible(product_id) or user_id=(select auth.uid()) or (select private.is_staff()));
create policy i_read on public.inquiries for select to authenticated using (private.owns(product_id) or sender_id=(select auth.uid()) or (select private.is_admin()));
create policy o_read on public.offers for select to authenticated using ((select auth.uid()) in (buyer_id,seller_id));
create policy oe_read on public.offer_events for select to authenticated using (exists(select 1 from public.offers o where o.id=offer_id and (select auth.uid()) in (o.buyer_id,o.seller_id)));
create policy n_read on public.notifications for select to authenticated using (user_id=(select auth.uid()));
create policy cl_read on public.claims for select to authenticated using (user_id=(select auth.uid()) or (select private.is_staff()));
create policy rp_read on public.reports for select to authenticated using ((select private.is_staff()));
create policy rp_upd on public.reports for update to authenticated using ((select private.is_staff())) with check ((select private.is_staff()));
create policy a_read on public.awards for select using (true);
create policy d_read on public.product_daily for select to authenticated using (private.owns(product_id) or (select private.is_staff()));
create policy s_read on public.subscribers for select to authenticated using ((select private.is_admin()));
create policy e_read on public.email_outbox for select to authenticated using (false);
create policy h_read on public.product_hits for select to authenticated using (false);
create policy st_read on public.settings for select using (true);
create policy st_ins on public.settings for insert to authenticated with check ((select private.is_admin()));
create policy st_upd on public.settings for update to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy pl_read on public.plans for select using (active or (select private.is_admin()));
create policy pl_upd on public.plans for update to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy sy_read on public.search_synonyms for select using (true);
create policy sy_ins on public.search_synonyms for insert to authenticated with check ((select private.is_admin()));
create policy sy_del on public.search_synonyms for delete to authenticated using ((select private.is_admin()));
create policy au_read on public.audit_log for select to authenticated using ((select private.is_admin()));

-- New accounts get a profile
create function private.new_user() returns trigger language plpgsql security definer set search_path='' as $$
declare base text; u text; n int:=0; begin
  base:=trim(both '-' from regexp_replace(lower(coalesce(nullif(new.raw_user_meta_data->>'full_name',''),'member')),'[^a-z0-9]+','-','g')); base:=left(base,30);
  if length(base)<3 then base:='member'; end if; u:=base;
  while exists(select 1 from public.profiles where username=u) loop n:=n+1; u:=base||'-'||substr(md5(random()::text),1,4); exit when n>20; end loop;
  insert into public.profiles(id,username,full_name) values(new.id,u,left(coalesce(new.raw_user_meta_data->>'full_name',''),80)); return new; end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function private.new_user();

-- People using the site can edit their product's words and pictures, never its status, counts, featured or verified marks.
create function private.guard_product() returns trigger language plpgsql set search_path='' as $$
begin
  new.updated_at:=case when tg_op='UPDATE' and (new.view_count,new.click_count,new.vote_count,new.save_count,new.trend_score,new.comment_count,new.review_count) is distinct from (old.view_count,old.click_count,old.vote_count,old.save_count,old.trend_score,old.comment_count,old.review_count) then old.updated_at else now() end;
  if current_user in ('authenticated','anon') then
    if tg_op='INSERT' then
      new.status:='draft'; new.launched_at:=null; new.review_note:=null; new.is_featured:=false; new.verified_owner:=false; new.vote_count:=0; new.save_count:=0; new.view_count:=0; new.click_count:=0; new.review_count:=0; new.rating_avg:=null; new.comment_count:=0; new.trend_score:=0; new.badge_status:=null; new.badge_checked_at:=null; new.edited_since_review:=false; new.category_text:=''; new.submitted_at:=null;
      if (select count(*) from public.products where owner_id=auth.uid() and status='draft')>=20 then raise exception 'You have too many drafts. Finish or delete some first.'; end if;
    else
      new.id:=old.id; new.status:=old.status; new.launched_at:=old.launched_at; new.review_note:=old.review_note; new.is_featured:=old.is_featured; new.verified_owner:=old.verified_owner; new.vote_count:=old.vote_count; new.save_count:=old.save_count; new.view_count:=old.view_count; new.click_count:=old.click_count; new.review_count:=old.review_count; new.rating_avg:=old.rating_avg; new.comment_count:=old.comment_count; new.trend_score:=old.trend_score; new.badge_status:=old.badge_status; new.badge_checked_at:=old.badge_checked_at; new.category_text:=old.category_text; new.submitted_at:=old.submitted_at; new.owner_id:=old.owner_id; new.created_at:=old.created_at; new.source_url:=old.source_url;
      if old.status not in ('draft','changes_requested','rejected') then new.slug:=old.slug; new.launch_at:=old.launch_at;
        if (new.name,new.tagline,new.description,new.website_url,new.logo_url,new.cover_url,new.screenshots) is distinct from (old.name,old.tagline,old.description,old.website_url,old.logo_url,old.cover_url,old.screenshots) then new.edited_since_review:=not private.is_staff(); end if; end if;
    end if;
  end if;
  new.search:=setweight(to_tsvector('simple',new.name),'A')||setweight(to_tsvector('english',new.tagline||' '||new.category_text),'B')||setweight(to_tsvector('english',coalesce(new.company_name,'')||' '||coalesce(new.founder_name,'')||' '||array_to_string(new.features,' ')||' '||array_to_string(new.attributes,' ')||' '||array_to_string(new.integrations,' ')),'C')||setweight(to_tsvector('english',left(new.description,4000)),'D');
  return new; end $$;
create trigger guard_product before insert or update on public.products for each row execute function private.guard_product();
create function private.guard_listing() returns trigger language plpgsql set search_path='' as $$ begin new.updated_at:=now();
  if current_user in ('authenticated','anon') and not private.is_staff() then
    if tg_op='INSERT' then new.revenue_status:='self_reported'; new.revenue_checked_at:=null; new.sold_at:=null; else new.revenue_status:=old.revenue_status; new.revenue_checked_at:=old.revenue_checked_at; new.sold_at:=old.sold_at; end if; end if; return new; end $$;
create trigger guard_listing before insert or update on public.listings for each row execute function private.guard_listing();
-- Changing the numbers removes an earlier check by staff.
create function private.fin_changed() returns trigger language plpgsql security definer set search_path='' as $$ begin update public.listings set revenue_status='self_reported', revenue_checked_at=null where product_id=new.product_id and revenue_status in ('manual','provider'); return new; end $$;
create trigger fin_changed after update on public.listing_financials for each row when ((old.monthly_revenue,old.monthly_profit,old.monthly_expenses,old.customers) is distinct from (new.monthly_revenue,new.monthly_profit,new.monthly_expenses,new.customers)) execute function private.fin_changed();
create function private.guard_profile() returns trigger language plpgsql set search_path='' as $$ begin new.id:=old.id; new.created_at:=old.created_at; new.updated_at:=now(); return new; end $$;
create trigger guard_profile before update on public.profiles for each row execute function private.guard_profile();
create function private.cat_text() returns trigger language plpgsql security definer set search_path='' as $$ declare p uuid:=coalesce(new.product_id,old.product_id); begin
  update public.products set category_text=coalesce((select string_agg(c.name||' '||coalesce(pa.name,''),' ') from public.product_categories pc join public.categories c on c.id=pc.category_id left join public.categories pa on pa.id=c.parent_id where pc.product_id=p),'') where id=p; return null; end $$;
create trigger cat_text after insert or delete on public.product_categories for each row execute function private.cat_text();

-- Product pictures
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('media','media',true,3145728,array['image/png','image/jpeg','image/webp']);
create policy media_ins on storage.objects for insert to authenticated with check (bucket_id='media' and (storage.foldername(name))[1]=(select auth.uid())::text);
create policy media_del on storage.objects for delete to authenticated using (bucket_id='media' and (storage.foldername(name))[1]=(select auth.uid())::text);
create policy media_sel on storage.objects for select to authenticated using (bucket_id='media' and (storage.foldername(name))[1]=(select auth.uid())::text);

-- The API roles need table access; the rules above decide which rows.
grant usage on schema public to anon, authenticated, service_role;
revoke all on all tables in schema public from anon, authenticated;
grant select on all tables in schema public to anon, authenticated;
grant insert, update, delete on all tables in schema public to authenticated;
revoke select on public.email_outbox, public.product_hits, public.vote_log, public.audit_log, public.subscribers, public.reports, public.claims, public.offers, public.offer_events, public.inquiries, public.notifications, public.user_roles, public.votes, public.bookmarks, public.listing_private, public.product_daily from anon;
grant all on all tables in schema public to service_role; grant usage, select on all sequences in schema public to authenticated, service_role;
