-- Dashboard numbers: staff only for the whole site, and owners see only their own
\set ON_ERROR_STOP on
create function pg_temp.ok(b boolean,t text) returns void language plpgsql as $$ begin if b is not true then raise exception 'FAILED: %',t; end if; raise notice 'ok: %',t; end $$;
create function pg_temp.fails(q text) returns boolean language plpgsql as $$ begin execute q; return false; exception when others then return true; end $$;
insert into auth.users(id,email) values('00000000-0000-0000-0000-0000000000c1','c1@t.co'),('00000000-0000-0000-0000-0000000000c2','c2@t.co'),('00000000-0000-0000-0000-0000000000c3','c3@t.co');
insert into user_roles values('00000000-0000-0000-0000-0000000000c3','moderator');
update products set owner_id='00000000-0000-0000-0000-0000000000c1' where slug='uzapoint'; update products set owner_id='00000000-0000-0000-0000-0000000000c2' where slug='bomahut';
insert into product_daily(product_id,day,views,clicks) select id,(now() at time zone 'Africa/Nairobi')::date,case slug when 'uzapoint' then 7 else 100 end,3 from products where slug in ('uzapoint','bomahut') on conflict(product_id,day) do update set views=excluded.views,clicks=excluded.clicks;
set role authenticated; set request.uid='00000000-0000-0000-0000-0000000000c1';
select pg_temp.ok((select sum((x->>'views')::int) from json_array_elements(my_charts(30)->'days') x)=7,'owner sees only own views');
select pg_temp.ok((select count(*) from json_object_keys(my_charts(30)->'top'))=1,'owner sees only own products');
select pg_temp.ok(json_array_length(my_charts(30)->'days')=60 and json_array_length(my_charts(30)->'months')=12,'days and months are complete');
select pg_temp.ok(pg_temp.fails('select admin_charts(30)'),'owner cannot see site numbers');
set request.uid='00000000-0000-0000-0000-0000000000c3';
select pg_temp.ok((admin_charts(30)->'months'->11->>'r') is null,'moderator cannot see income');
select pg_temp.ok((select sum((x->>'v')::int) from json_array_elements(admin_charts(7)->'days') x)>=107,'staff see all views');
reset role; set role anon; select pg_temp.ok(pg_temp.fails('select my_charts(30)') and pg_temp.fails('select admin_charts(30)'),'visitors see nothing'); reset role;
