-- Run on a test database after all migrations
\set ON_ERROR_STOP on
begin;
create function pg_temp.ok(c boolean,m text) returns text language plpgsql as $$ begin if c is not true then raise exception 'FAIL %',m; end if; return 'ok '||m; end $$;
create function pg_temp.fails(q text) returns boolean language plpgsql as $$ begin execute q; return false; exception when others then return true; end $$;
insert into auth.users(id,email,email_confirmed_at) values('00000000-0000-0000-0000-0000000000b1','bo@test.invalid',now()),('00000000-0000-0000-0000-0000000000b2','ba@test.invalid',now()),('00000000-0000-0000-0000-0000000000b3','bm@test.invalid',now());
insert into user_roles values('00000000-0000-0000-0000-0000000000b2','admin'),('00000000-0000-0000-0000-0000000000b3','moderator');
insert into products(id,owner_id,slug,name,status) values('b0000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-0000000000b1','badge-app','Badge App','published'),('b0000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-0000000000b1','badge-draft','Badge Draft','draft');
select pg_temp.ok((select count(*)>=12 from badges),'starter badges'); select min(id) as b from badges \gset
set role authenticated; set request.uid='00000000-0000-0000-0000-0000000000b1';
select pg_temp.ok(pg_temp.fails($$insert into product_badges(product_id,badge_id) select 'b0000000-0000-0000-0000-000000000001',min(id) from badges$$),'owner cannot give a badge');
select pg_temp.ok(pg_temp.fails($$insert into badges(name,about,shape,color,icon) values('Fake one','Made by me','seal','gold','star')$$),'owner cannot make a badge');
set request.uid='00000000-0000-0000-0000-0000000000b3'; select pg_temp.ok(pg_temp.fails($$insert into product_badges(product_id,badge_id) select 'b0000000-0000-0000-0000-000000000001',min(id) from badges$$),'moderator cannot give a badge');
set request.uid='00000000-0000-0000-0000-0000000000b2'; insert into product_badges(product_id,badge_id,note) values('b0000000-0000-0000-0000-000000000001',:b,'Good work'),('b0000000-0000-0000-0000-000000000002',:b,null);
select pg_temp.ok((select count(*)=2 from product_badges where product_id::text like 'b0000000%'),'admin gives badges');
reset role; select pg_temp.ok((select count(*)=2 from notifications where user_id='00000000-0000-0000-0000-0000000000b1' and title like '%new badge%'),'owner is told'); select pg_temp.ok((select count(*)>=2 from audit_log where action='badge_given'),'staff record');
set role anon; set request.uid=''; select pg_temp.ok((select count(*)=1 from product_badges where product_id::text like 'b0000000%'),'visitors see only live products');
set role authenticated; set request.uid='00000000-0000-0000-0000-0000000000b1'; delete from product_badges where product_id::text like 'b0000000%'; reset role; select pg_temp.ok((select count(*)=2 from product_badges where product_id::text like 'b0000000%'),'owner cannot remove a badge');
set role authenticated; set request.uid='00000000-0000-0000-0000-0000000000b2'; delete from product_badges where product_id::text like 'b0000000%'; reset role; select pg_temp.ok((select count(*)=0 from product_badges where product_id::text like 'b0000000%') and exists(select 1 from audit_log where action='badge_removed'),'admin removes');
rollback;

-- automatic website badge checks
create or replace function pg_temp.fails(s text) returns boolean language plpgsql as $$ begin execute s; return false; exception when others then raise notice 'blocked: %',sqlerrm; return true; end $$;
create or replace function pg_temp.ok(c boolean,m text) returns void language plpgsql as $$ begin if c is not true then raise exception 'FAILED: %',m; end if; raise notice 'ok: %',m; end $$;
reset role; insert into auth.users(id,email,email_confirmed_at) values('00000000-0000-0000-0000-0000000000b9','badge9@test.invalid',now()) on conflict do nothing;
insert into products(id,owner_id,slug,name,status,launched_at,website_url) values('20000000-0000-0000-0000-0000000000b9','00000000-0000-0000-0000-0000000000b9','badge-web','Badge Web','published',now(),'https://www.badgeweb.co.ke/home');
update products set badge_checked_at=now() where slug<>'badge-web'; create temp table t9 as select updated_at from products where slug='badge-web';
select pg_temp.ok((select string_agg(slug,',')='badge-web' from take_badge_checks(10)),'new product is due'); select pg_temp.ok((select count(*)=0 from take_badge_checks(10)),'taken once a day');
select save_badge_check('20000000-0000-0000-0000-0000000000b9','missing'); select pg_temp.ok((select badge_status='missing' from products where slug='badge-web'),'missing');
select save_badge_check('20000000-0000-0000-0000-0000000000b9','found'); select pg_temp.ok((select badge_status='installed' from products where slug='badge-web') and exists(select 1 from notifications where title='We found your badge'),'found and told');
select save_badge_check('20000000-0000-0000-0000-0000000000b9','down'); select save_badge_check('20000000-0000-0000-0000-0000000000b9','missing'); select pg_temp.ok((select badge_status='installed' from products where slug='badge-web'),'one miss is forgiven');
select save_badge_check('20000000-0000-0000-0000-0000000000b9','missing'); select pg_temp.ok((select badge_status='missing' from products where slug='badge-web') and exists(select 1 from notifications where title='Your badge is gone'),'gone after two');
select badge_seen('badge-web','evil.com'); select pg_temp.ok((select badge_seen_at is null from products where slug='badge-web'),'other websites do not count');
select badge_seen('badge-web','badgeweb.co.ke'); select save_badge_check('20000000-0000-0000-0000-0000000000b9','missing'); select pg_temp.ok((select badge_status='installed' from products where slug='badge-web'),'seen by visitors counts');
select pg_temp.ok((select p.updated_at=t9.updated_at from products p,t9 where slug='badge-web'),'a check is not an edit');
set role authenticated; set request.uid='00000000-0000-0000-0000-0000000000b9'; select pg_temp.ok(pg_temp.fails('select * from take_badge_checks(1)'),'people cannot run checks'); update products set badge_seen_at=null,badge_fails=9 where slug='badge-web'; select pg_temp.ok((select badge_seen_at is not null and badge_fails=0 from products where slug='badge-web'),'owner cannot change it'); reset role;
