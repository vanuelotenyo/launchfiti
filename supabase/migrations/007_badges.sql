-- Badges that the LaunchFiti team gives to products
create table public.badges(id int generated always as identity primary key, name text not null unique check (length(name) between 2 and 28), about text not null check (length(about) between 5 and 160), shape text not null check (shape in ('seal','hex','shield','star','laurel','gem')), color text not null check (color in ('purple','pink','orange','green','blue','gold','night','red','teal')), icon text not null check (icon ~ '^[a-z]{2,12}$'), sort int not null default 50, active boolean not null default true, created_at timestamptz not null default now());
create table public.product_badges(product_id uuid not null references public.products on delete cascade, badge_id int not null references public.badges on delete cascade, note text check (length(note)<=160), given_at timestamptz not null default now(), ends_at timestamptz, primary key(product_id,badge_id));
create index on public.product_badges(badge_id);
alter table public.badges enable row level security; alter table public.product_badges enable row level security;
revoke all on public.badges, public.product_badges from anon, authenticated;
grant select on public.badges, public.product_badges to anon, authenticated;
grant insert, update on public.badges to authenticated; grant insert, update, delete on public.product_badges to authenticated;
grant all on public.badges, public.product_badges to service_role;
create policy bd_read on public.badges for select using (active or (select private.is_staff()));
create policy bd_add on public.badges for insert to authenticated with check ((select private.is_admin()));
create policy bd_edit on public.badges for update to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy pb_read on public.product_badges for select using (private.is_visible(product_id));
create policy pb_admin on public.product_badges for all to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
-- Tells the owner and keeps a staff record
create function private.badge_given() returns trigger language plpgsql security definer set search_path='' as $$ declare p record; b text; begin
  select name into b from public.badges where id=coalesce(new.badge_id,old.badge_id);
  if tg_op='DELETE' then perform private.log('badge_removed','product',old.product_id::text,b); return old; end if;
  select name,slug,owner_id into p from public.products where id=new.product_id;
  perform private.log('badge_given','product',new.product_id::text,b);
  perform private.notify(p.owner_id,p.name||' has a new badge: '||b,coalesce(new.note,'The LaunchFiti team gave your product this badge. You can also show it on your website.'),'/badges?product='||p.slug,'badge:'||new.product_id||':'||new.badge_id||':'||extract(epoch from new.given_at)::bigint); return new; end $$;
revoke execute on function private.badge_given() from public, anon, authenticated;
create trigger badge_given after insert or delete on public.product_badges for each row execute function private.badge_given();
insert into public.badges(name,about,shape,color,icon,sort) values
('LaunchFiti Pick','Chosen by the LaunchFiti team.','laurel','purple','rocket',1),
('Made in Kenya','Built by a team in Kenya.','shield','green','kenya',2),
('Best for Small Shops','A good choice for small shops and kiosks.','hex','orange','shop',3),
('Easy to Use','Simple to set up and learn.','seal','blue','check',4),
('Great Support','The team answers customers and helps them.','hex','teal','chat',5),
('Good Value','You get a lot for the price.','seal','gold','percent',6),
('Rising Star','A new product that people are starting to notice.','star','pink','star',7),
('M-Pesa Ready','Takes M-Pesa payments.','shield','teal','phone',8),
('Works Offline','Keeps working when the internet is down.','gem','night','off',9),
('Built for Schools','Made for schools, teachers and parents.','hex','blue','school',10),
('New Idea','Does something in a fresh way.','gem','pink','bulb',11),
('Top Product','One of the strongest products on LaunchFiti.','laurel','gold','trophy',12);
