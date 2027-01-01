-- Updates, sources, blocking, chat reports, files, reminders and the monthly report
\set ON_ERROR_STOP on
create function pg_temp.ok(b boolean,t text) returns void language plpgsql as $$ begin if b is not true then raise exception 'FAILED: %',t; end if; raise notice 'ok: %',t; end $$;
create function pg_temp.fails(q text) returns boolean language plpgsql as $$ begin execute q; return false; exception when others then return true; end $$;
\set a '00000000-0000-0000-0000-0000000000d1'
\set b '00000000-0000-0000-0000-0000000000d2'
\set c '00000000-0000-0000-0000-0000000000d3'
insert into auth.users(id,email,email_confirmed_at) values(:'a','d1@t.co',now()),(:'b','d2@t.co',now()),(:'c','d3@t.co',now());
update products set owner_id=:'a',launched_at=now()-interval '70 days' where slug='workpay' returning id as p \gset
insert into listings(product_id,asking_price,negotiable) values(:'p',500000,true);
set role authenticated; set request.uid=:'a';
select post_update(:'p','New report page','You can now print a monthly report.'); select pg_temp.ok((select count(*)=1 from product_updates),'owner posts an update');
set request.uid=:'b'; select pg_temp.ok(pg_temp.fails(format('select post_update(%L,%L,%L)',:'p','Not mine at all','This is not my product.')),'others cannot post'); select pg_temp.ok(pg_temp.fails('select hide_update(1)'),'others cannot remove');
select pg_temp.ok(pg_temp.fails(format('insert into product_updates(product_id,title,body) values(%L,%L,%L)',:'p','Direct write','Direct write here')),'no direct writes');
select make_offer(:'p',400000,'I want to buy this business.','1 month',null,null) as o \gset
select pg_temp.ok(pg_temp.fails(format('select act_offer(%L,%L,null,%L)',:'o','message','Hello')),'chat messages are off'); select pg_temp.ok(pg_temp.fails(format('select block_person(%L,true)',:'o')) and pg_temp.fails(format('select report_chat(%L,%L)',:'o','A long enough reason')) and not private.chat_open(:'o'),'files, blocking and chat reports are off');
select act_offer(:'o','counter',450000,null); select pg_temp.ok((select amount=450000 from offers where id=:'o'),'offers still work'); reset role;
set role anon; select track_source(:'p','visitor-0001','Google'); select track_source(:'p','visitor-0001','Facebook'); select track_source(:'p','visitor-0002','Google'); select pg_temp.ok(pg_temp.fails('select * from product_sources') and pg_temp.fails('select my_sources(30)'),'visitors cannot read sources');
reset role; set role authenticated; set request.uid=:'a'; select pg_temp.ok((my_sources(30)->0->>'name')='Google' and (my_sources(30)->0->>'n')::int=2 and json_array_length(my_sources(30))=1,'one source for each visitor a day'); set request.uid=:'b'; select pg_temp.ok(json_array_length(my_sources(30))=0,'others see nothing');
reset role; update products set status='scheduled',launch_at=now()+interval '5 hours' where slug='zeraki'; update products set owner_id=:'c' where slug='zeraki'; select private.reminders(); select private.reminders();
select pg_temp.ok((select count(*)=1 from notifications where user_id=:'c' and title like '%launches soon'),'one launch reminder');
select pg_temp.ok((select count(*)<=1 from notifications where user_id=:'a' and title like 'Your LaunchFiti report%'),'never two monthly reports');
