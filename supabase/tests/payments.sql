-- Run on a throwaway database after workflows.sql
create or replace function pg_temp.fails(s text) returns boolean language plpgsql as $$ begin execute s; return false; exception when others then raise notice 'blocked: %',sqlerrm; return true; end $$;
create or replace function pg_temp.ok(c boolean,m text) returns void language plpgsql as $$ begin if c is not true then raise exception 'FAILED: %',m; end if; raise notice 'ok: %',m; end $$;
insert into auth.users(id,email,email_confirmed_at) values('00000000-0000-0000-0000-000000000021','payer@test.invalid',now()),('00000000-0000-0000-0000-000000000022','other@test.invalid',now());
set role authenticated; set request.uid='00000000-0000-0000-0000-000000000021';
insert into products(id,owner_id,slug,name,priority,feature_weeks,featured_until) values('20000000-0000-0000-0000-000000000001',auth.uid(),'pay-app','Pay App',true,9,now()+interval '1 year');
update products set priority=true,feature_weeks=9,featured_until=now()+interval '1 year' where slug='pay-app';
select pg_temp.ok((select not priority and feature_weeks=0 and featured_until is null from products where slug='pay-app'),'owner cannot give self paid places');
select start_payment('20000000-0000-0000-0000-000000000001','featured')->>'reference' as r \gset
select pg_temp.ok((select amount=1499 from payments where reference=:'r'),'price comes from the database');
select pg_temp.ok(pg_temp.fails(format('select finish_payment(%L,true,149900,''KES'',''card'')',:'r')),'user cannot mark as paid');
select pg_temp.ok(pg_temp.fails($$update payments set status='paid'$$),'user cannot edit payments');
set request.uid='00000000-0000-0000-0000-000000000022'; select pg_temp.ok((select count(*)=0 from payments),'others cannot see payments');
select pg_temp.ok(pg_temp.fails($$select start_payment('20000000-0000-0000-0000-000000000001','featured')$$),'cannot pay for another product');
reset role; select pg_temp.ok(finish_payment(:'r',true,149900,'KES','mobile_money')='paid','payment'); select pg_temp.ok(finish_payment(:'r',true,149900,'KES','mobile_money')='paid','repeat is safe');
select pg_temp.ok((select feature_weeks=1 and not is_featured from products where slug='pay-app'),'week waits for launch and is added once');
update products set status='published',launched_at=now() where slug='pay-app'; select pg_temp.ok((select is_featured and feature_weeks=0 and featured_until between now()+interval '6 days' and now()+interval '8 days' from products where slug='pay-app'),'week starts at launch');
update products set featured_until=now()-interval '1 minute' where slug='pay-app'; select private.end_promotions(); select pg_temp.ok((select not is_featured and featured_until is null from products where slug='pay-app'),'promotion ends by itself');
set role authenticated; set request.uid='00000000-0000-0000-0000-000000000021'; select start_payment('20000000-0000-0000-0000-000000000001','featured')->>'reference' as r2 \gset
reset role; select pg_temp.ok(finish_payment(:'r2',true,100,'KES','card')='wrong_amount','wrong amount is refused'); select pg_temp.ok((select not is_featured from products where slug='pay-app'),'wrong amount gives nothing');
set role authenticated; select start_payment('20000000-0000-0000-0000-000000000001','featured')->>'reference' as r3 \gset
reset role; select finish_payment(:'r3',true,149900,'KES','card'); select pg_temp.ok((select is_featured from products where slug='pay-app'),'live product is featured at once'); select refund_payment(:'r3',149900); select pg_temp.ok((select not is_featured from products where slug='pay-app'),'refund removes the place');
