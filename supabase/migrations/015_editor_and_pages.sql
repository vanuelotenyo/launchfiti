-- The writing editor, website pages made by staff, and old web addresses that keep working.
alter table public.posts add column faqs jsonb not null default '[]' check (jsonb_typeof(faqs)='array'), add column noindex boolean not null default false, add column old_slugs text[] not null default '{}';
-- Text now keeps its formatting, so it needs more room than the letters a person sees.
alter table public.posts drop constraint posts_body_check, add constraint posts_body_check check (length(body)<=150000);
alter table public.products drop constraint products_description_check, add constraint products_description_check check (length(description)<=12000);
alter table public.companies drop constraint companies_about_check, add constraint companies_about_check check (length(about)<=5000);
alter table public.product_updates drop constraint product_updates_body_check, add constraint product_updates_body_check check (length(body) between 10 and 4000);

create table public.pages(id uuid primary key default gen_random_uuid(), slug text unique not null check (slug ~ '^[a-z0-9-]{2,90}$'), title text not null check (length(title) between 2 and 140), excerpt text not null default '' check (length(excerpt)<=300), body text not null default '' check (length(body)<=150000), cover_url text check (cover_url is null or cover_url ~ '^(https://|/)'), faqs jsonb not null default '[]' check (jsonb_typeof(faqs)='array'), noindex boolean not null default false, author_id uuid references public.profiles on delete set null, status text not null default 'draft' check (status in ('draft','published')), publish_at timestamptz, seo_title text, seo_description text, old_slugs text[] not null default '{}', created_at timestamptz not null default now(), updated_at timestamptz not null default now(), check (status='draft' or publish_at is not null));
create index on public.pages(author_id);
alter table public.pages enable row level security;
revoke all on public.pages from anon,authenticated; grant all on public.pages to service_role; grant select on public.pages to anon,authenticated; grant insert,update,delete on public.pages to authenticated;
create policy pg_read on public.pages for select using ((status='published' and publish_at<=now()) or (select private.is_admin()));
create policy pg_all on public.pages for all to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create trigger touch before update on public.pages for each row execute function private.touch();

-- When a web address changes, the old one is remembered and sends people to the new one.
create function private.keep_slug() returns trigger language plpgsql set search_path='' as $$ begin
  if new.slug is distinct from old.slug then new.old_slugs:=array_remove(array_remove(old.old_slugs,new.slug),old.slug)||old.slug; end if; return new; end $$;
create trigger keep_slug before update of slug on public.posts for each row execute function private.keep_slug();
create trigger keep_slug before update of slug on public.pages for each row execute function private.keep_slug();
create index on public.posts using gin(old_slugs); create index on public.pages using gin(old_slugs);

-- Staff history remembers what was deleted.
create function private.log_removed() returns trigger language plpgsql security definer set search_path='' as $$ begin perform private.log('deleted',tg_argv[0],old.id::text,old.title); return old; end $$;
create trigger log_removed after delete on public.posts for each row execute function private.log_removed('article');
create trigger log_removed after delete on public.pages for each row execute function private.log_removed('page');
revoke execute on function private.keep_slug(),private.log_removed() from public,anon,authenticated;

do $$ declare d text; begin d:=pg_get_functiondef('public.post_update(uuid,text,text)'::regprocedure);
  if position('left(trim(p_body),1500)' in d)=0 then raise exception 'post_update changed'; end if;
  execute replace(d,'left(trim(p_body),1500)','trim(p_body)'); end $$;
