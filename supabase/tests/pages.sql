-- Run on a test database after all migrations
\set ON_ERROR_STOP on
begin;
create function pg_temp.ok(c boolean,m text) returns text language plpgsql as $$ begin if c is not true then raise exception 'FAIL %',m; end if; return 'ok '||m; end $$;
create function pg_temp.fails(q text) returns boolean language plpgsql as $$ begin execute q; return false; exception when others then return true; end $$;
insert into auth.users(id,email,email_confirmed_at) values('00000000-0000-0000-0000-0000000000c1','co@test.invalid',now()),('00000000-0000-0000-0000-0000000000c2','ca@test.invalid',now()),('00000000-0000-0000-0000-0000000000c3','cm@test.invalid',now());
insert into user_roles values('00000000-0000-0000-0000-0000000000c2','admin'),('00000000-0000-0000-0000-0000000000c3','moderator');
set role authenticated; set request.uid='00000000-0000-0000-0000-0000000000c2';
insert into pages(slug,title,body,status,publish_at) values('zz-live','Live page','<p>Hi</p>','published',now()-interval '1 minute'),('zz-later','Later page','<p>Hi</p>','published',now()+interval '1 day'),('zz-draft','Draft page','<p>Hi</p>','draft',null);
insert into posts(slug,title,body,status,publish_at) values('zz-post','A test article','<p>Hi</p>','published',now()-interval '1 minute');
update pages set slug='zz-new' where slug='zz-live'; update posts set slug='zz-post-2' where slug='zz-post';
select pg_temp.ok((select old_slugs='{zz-live}' from pages where slug='zz-new'),'old page address kept'); select pg_temp.ok((select old_slugs='{zz-post}' from posts where slug='zz-post-2'),'old article address kept');
update pages set slug='zz-live' where slug='zz-new'; select pg_temp.ok((select old_slugs='{zz-new}' from pages where slug='zz-live'),'moving back does not loop');
set role anon; set request.uid=''; select pg_temp.ok((select array_agg(slug)='{zz-live}' from pages where slug like 'zz-%'),'visitors see only live pages'); select pg_temp.ok(pg_temp.fails($$insert into pages(slug,title) values('zz-x','Nope')$$),'visitor cannot add');
set role authenticated; set request.uid='00000000-0000-0000-0000-0000000000c1'; select pg_temp.ok(pg_temp.fails($$insert into pages(slug,title) values('zz-x','Nope')$$),'member cannot add'); delete from pages where slug='zz-live';
set request.uid='00000000-0000-0000-0000-0000000000c3'; select pg_temp.ok(pg_temp.fails($$insert into pages(slug,title) values('zz-x','Nope')$$),'moderator cannot add'); delete from posts where slug='zz-post-2';
reset role; select pg_temp.ok((select count(*)=3 from pages where slug like 'zz-%') and exists(select 1 from posts where slug='zz-post-2'),'others cannot delete');
set role authenticated; set request.uid='00000000-0000-0000-0000-0000000000c2'; delete from pages where slug like 'zz-%'; delete from posts where slug='zz-post-2'; reset role;
select pg_temp.ok((select count(*)=3 from audit_log where action='deleted' and entity='page' and actor_id='00000000-0000-0000-0000-0000000000c2') and exists(select 1 from audit_log where action='deleted' and entity='article'),'staff record');
rollback;
