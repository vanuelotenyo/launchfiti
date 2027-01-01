-- A paid plan that skips the launch date. An approved product goes live as soon as the payment is confirmed.
-- A product still waiting for review goes to the front of the line, and goes live as soon as it is approved.
update public.plans set sort=sort+1 where sort>=3;
insert into public.plans(slug,name,price,period,active,benefits,sort) values('launch-now','Launch Now',999,'once',true,array['Everything in Priority','Skips your launch date','Already approved: live right after you pay','Still in review: live as soon as we approve it'],3);
do $$ declare d text; n text; begin
  d:=pg_get_functiondef('public.start_payment(uuid,text,integer)'::regprocedure);
  n:=replace(d,'if l.slug like ''featured%'' and p.featured_spot','if l.slug=''launch-now'' then if p.status<>''scheduled'' and not exists(select 1 from public.products where id=p.id and status=''pending'' and launch_at>now()) then raise exception ''This product has no launch date to skip.''; end if; end if;
  if l.slug like ''featured%'' and p.featured_spot');
  if n=d then raise exception 'start_payment has changed. Check this file first.'; end if; execute n;
  d:=pg_get_functiondef('public.finish_payment(text,boolean,bigint,text,text)'::regprocedure);
  n:=replace(d,'  else update public.products set priority=true,feature_days=','  elsif y.plan_slug=''launch-now'' then
    update public.products set status=''published'',launched_at=now(),launch_at=now(),priority=true,edited_since_review=false where id=y.product_id and status=''scheduled'' returning slug into a;
    if found then perform private.notify(y.user_id,y.product_name||'' is now live'',''Your product is on LaunchFiti. Share the link with your customers.'',''/product/''||a.slug,''live:''||y.product_id||'':''||current_date);
    else update public.products set priority=true,launch_at=null where id=y.product_id and status in (''pending'',''changes_requested'',''draft'',''rejected'',''unpublished'');
      if not found then update public.payments set note=''It was already live. Send this money back.'' where id=y.id;
        for a in select user_id from public.user_roles where role::text in (''admin'',''superadmin'') loop perform private.notify(a.user_id,''Refund needed: ''||y.product_name,''A Launch Now payment arrived after the product was already live. Refund it in Paystack.'',''/admin/payments'',''late:''||y.reference||'':''||a.user_id); end loop; end if; end if;
  else update public.products set priority=true,feature_days=');
  if n=d then raise exception 'finish_payment has changed. Check this file first.'; end if; execute n;
end $$;
