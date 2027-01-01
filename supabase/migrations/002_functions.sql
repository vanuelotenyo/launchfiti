-- Workflows. Each function checks who is calling before it changes anything.
create function private.notify(p_user uuid,p_title text,p_body text,p_link text,p_key text default null) returns void language plpgsql security definer set search_path='' as $$
declare e text; w boolean; begin if p_user is null then return; end if;
  insert into public.notifications(user_id,title,body,link) values(p_user,p_title,p_body,p_link);
  select u.email,p.email_updates into e,w from auth.users u join public.profiles p on p.id=u.id where u.id=p_user;
  if e is not null and w then insert into public.email_outbox(to_email,subject,body,link,link_label,dedupe_key) values(e,p_title,coalesce(p_body,''),p_link,'Open LaunchFiti',p_key) on conflict(dedupe_key) do nothing; end if; end $$;
create function private.need_user() returns uuid language plpgsql stable security definer set search_path='' as $$
declare u uuid:=auth.uid(); begin if u is null then raise exception 'Please log in first.'; end if;
  if not exists(select 1 from auth.users where id=u and email_confirmed_at is not null) then raise exception 'Please confirm your email address first.'; end if; return u; end $$;
create function private.log(a text,e text,i text,r text default null) returns void language sql security definer set search_path='' as $$ insert into public.audit_log(actor_id,action,entity,entity_id,reason) values(auth.uid(),a,e,i,r) $$;

create function public.toggle_vote(p_product uuid) returns json language plpgsql security definer set search_path='' as $$
declare u uuid:=private.need_user(); o uuid; n int; voted boolean; begin
  select owner_id into o from public.products where id=p_product and status='published'; if not found then raise exception 'This product is not open for votes.'; end if;
  if o=u then raise exception 'You cannot vote for your own product.'; end if;
  if (select count(*) from public.vote_log where user_id=u and created_at>now()-interval '1 hour')>=40 then raise exception 'You are voting too fast. Please wait a while.'; end if;
  delete from public.votes where user_id=u and product_id=p_product; voted:=not found;
  if voted then insert into public.votes(user_id,product_id) values(u,p_product) on conflict do nothing; end if;
  insert into public.vote_log(user_id,product_id,action) values(u,p_product,case when voted then 'vote' else 'remove' end);
  select count(*) into n from public.votes where product_id=p_product; update public.products set vote_count=n where id=p_product;
  return json_build_object('on',voted,'count',n); end $$;
create function public.toggle_save(p_product uuid) returns json language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); n int; s boolean; begin if u is null then raise exception 'Please log in first.'; end if;
  if not private.is_visible(p_product) then raise exception 'Product not found.'; end if;
  delete from public.bookmarks where user_id=u and product_id=p_product; s:=not found;
  if s then insert into public.bookmarks(user_id,product_id) values(u,p_product) on conflict do nothing; end if;
  select count(*) into n from public.bookmarks where product_id=p_product; update public.products set save_count=n where id=p_product;
  return json_build_object('on',s,'count',n); end $$;

create function private.recount(p uuid) returns void language sql security definer set search_path='' as $$
  update public.products set review_count=(select count(*) from public.reviews where product_id=p and not hidden), rating_avg=(select round(avg(rating),2) from public.reviews where product_id=p and not hidden), comment_count=(select count(*) from public.comments where product_id=p and not hidden) where id=p $$;
create function private.recount_t() returns trigger language plpgsql security definer set search_path='' as $$ begin perform private.recount(coalesce(new.product_id,old.product_id)); return null; end $$;
create trigger rc1 after insert or update or delete on public.comments for each row execute function private.recount_t();
create trigger rc2 after insert or update or delete on public.reviews for each row execute function private.recount_t();
create function public.add_review(p_product uuid,p_rating int,p_body text) returns void language plpgsql security definer set search_path='' as $$
declare u uuid:=private.need_user(); p record; begin select id,owner_id,name,slug into p from public.products where id=p_product and status='published'; if not found then raise exception 'Product not found.'; end if;
  if p.owner_id=u then raise exception 'You cannot review your own product.'; end if;
  insert into public.reviews(product_id,user_id,rating,body) values(p_product,u,p_rating,trim(p_body)) on conflict(product_id,user_id) do update set rating=excluded.rating, body=excluded.body, created_at=now();
  perform private.notify(p.owner_id,'New review for '||p.name,'Someone left a '||p_rating||' star review.','/product/'||p.slug||'#reviews','review:'||p_product||':'||u); end $$;
create function public.add_comment(p_product uuid,p_parent bigint,p_body text) returns void language plpgsql security definer set search_path='' as $$
declare u uuid:=private.need_user(); p record; pu uuid; c bigint; begin select id,owner_id,name,slug into p from public.products where id=p_product and status='published'; if not found then raise exception 'Product not found.'; end if;
  if (select count(*) from public.comments where user_id=u and created_at>now()-interval '10 minutes')>=10 then raise exception 'You are commenting too fast. Please wait a while.'; end if;
  if p_parent is not null then select user_id into pu from public.comments where id=p_parent and product_id=p_product and parent_id is null and not hidden; if not found then raise exception 'That comment was removed.'; end if; end if;
  insert into public.comments(product_id,user_id,parent_id,body) values(p_product,u,p_parent,trim(p_body)) returning id into c;
  if p.owner_id is distinct from u then perform private.notify(p.owner_id,'New comment on '||p.name,left(p_body,200),'/product/'||p.slug||'#comments','comment:'||c); end if;
  if pu is not null and pu<>u and pu is distinct from p.owner_id then perform private.notify(pu,'New reply on '||p.name,left(p_body,200),'/product/'||p.slug||'#comments','reply:'||c); end if; end $$;
create function public.hide_content(p_kind text,p_id bigint,p_hide boolean,p_reason text) returns void language plpgsql security definer set search_path='' as $$ begin
  if not private.is_staff() then raise exception 'Not allowed.'; end if; if p_hide and length(coalesce(trim(p_reason),''))<3 then raise exception 'Please give a reason.'; end if;
  if p_kind='comment' then update public.comments set hidden=p_hide where id=p_id; else update public.reviews set hidden=p_hide where id=p_id; end if;
  perform private.log(case when p_hide then 'hide' else 'show' end,p_kind,p_id::text,p_reason); end $$;

-- Product review workflow
create function public.submit_product(p_id uuid,p_launch timestamptz default null) returns void language plpgsql security definer set search_path='' as $$
declare u uuid:=private.need_user(); p public.products; begin select * into p from public.products where id=p_id and owner_id=u for update; if not found then raise exception 'Product not found.'; end if;
  if p.status not in ('draft','changes_requested','rejected','unpublished') then raise exception 'This product was already sent for review.'; end if;
  if length(p.tagline)<10 then raise exception 'Please add a tagline of at least 10 letters.'; end if; if length(p.description)<60 then raise exception 'Please add a longer description (at least 60 letters).'; end if;
  if p.website_url is null and p.repo_url is null and p.demo_url is null then raise exception 'Please add your website, demo or repository link.'; end if;
  if not exists(select 1 from public.product_categories where product_id=p_id) then raise exception 'Please choose a category.'; end if;
  if p_launch is not null and p_launch>now()+interval '180 days' then raise exception 'Choose a launch date within 6 months.'; end if;
  update public.products set status='pending', submitted_at=now(), launch_at=case when p_launch>now() then p_launch end, review_note=null where id=p_id;
  perform private.notify(u,'We received '||p.name,'Our team will review your product. We will tell you when it is approved or if something needs fixing.','/dashboard/products','submit:'||p_id||':'||extract(epoch from now())::bigint); end $$;
create function public.owner_set_status(p_id uuid,p_action text) returns void language plpgsql security definer set search_path='' as $$ declare s public.product_status; begin
  select status into s from public.products where id=p_id and owner_id=auth.uid() for update; if not found then raise exception 'Product not found.'; end if;
  if p_action='unpublish' and s in ('published','scheduled','pending') then update public.products set status='unpublished' where id=p_id;
  elsif p_action='archive' and s in ('draft','unpublished','rejected','changes_requested') then update public.products set status='archived' where id=p_id;
  elsif p_action='restore' and s='archived' then update public.products set status='draft' where id=p_id; else raise exception 'That is not possible right now.'; end if; perform private.log(p_action,'product',p_id::text); end $$;
create function public.moderate_product(p_id uuid,p_action text,p_reason text default null) returns void language plpgsql security definer set search_path='' as $$
declare p public.products; t text; b text; begin if not private.is_staff() then raise exception 'Not allowed.'; end if;
  select * into p from public.products where id=p_id for update; if not found then raise exception 'Product not found.'; end if;
  if p_action in ('reject','changes','suspend') and length(coalesce(trim(p_reason),''))<5 then raise exception 'Please write the reason. The owner will see it.'; end if;
  if p_action='approve' then if p.status not in ('pending','suspended','rejected','changes_requested') then raise exception 'Only products waiting for review can be approved.'; end if;
    if p.launch_at>now() then update public.products set status='scheduled',review_note=null,edited_since_review=false where id=p_id; t:=p.name||' is approved'; b:='It will go live on '||to_char(p.launch_at at time zone 'Africa/Nairobi','DD Mon YYYY at HH24:MI')||' East Africa Time.';
    else update public.products set status='published',launched_at=coalesce(launched_at,now()),review_note=null,edited_since_review=false where id=p_id; t:=p.name||' is now live'; b:='Your product is on LaunchFiti. Share the link with your customers.'; end if;
  elsif p_action='reject' then update public.products set status='rejected',review_note=p_reason where id=p_id; t:=p.name||' was not approved'; b:=p_reason;
  elsif p_action='changes' then update public.products set status='changes_requested',review_note=p_reason where id=p_id; t:='Please fix '||p.name; b:=p_reason;
  elsif p_action='suspend' then update public.products set status='suspended',review_note=p_reason where id=p_id; t:=p.name||' was taken down'; b:=p_reason;
  elsif p_action='feature' then if not private.is_admin() then raise exception 'Only admins can feature products.'; end if; update public.products set is_featured=not is_featured where id=p_id;
  elsif p_action='checked' then update public.products set edited_since_review=false where id=p_id;
  else raise exception 'Unknown action.'; end if;
  perform private.log(p_action,'product',p_id::text,p_reason);
  if t is not null then perform private.notify(p.owner_id,t,b,case when p_action='approve' and coalesce(p.launch_at<=now(),true) then '/product/'||p.slug else '/dashboard/products' end,p_action||':'||p_id||':'||extract(epoch from now())::bigint); end if; end $$;
create function public.moderate_revenue(p_id uuid,p_status text,p_reason text) returns void language plpgsql security definer set search_path='' as $$ begin
  if not private.is_admin() then raise exception 'Not allowed.'; end if; if p_status not in ('unverified','self_reported','manual') then raise exception 'Unknown status.'; end if; if length(coalesce(trim(p_reason),''))<5 then raise exception 'Write what evidence you checked.'; end if;
  update public.listings set revenue_status=p_status,revenue_checked_at=case when p_status='manual' then now() end where product_id=p_id; perform private.log('revenue:'||p_status,'product',p_id::text,p_reason); end $$;
create function public.claim_product(p_id uuid,p_email text,p_proof text) returns void language plpgsql security definer set search_path='' as $$ declare u uuid:=private.need_user(); begin
  if not exists(select 1 from public.products where id=p_id and owner_id is null and status='published') then raise exception 'This product already has an owner.'; end if;
  insert into public.claims(product_id,user_id,work_email,proof) values(p_id,u,left(p_email,200),trim(p_proof)) on conflict(product_id,user_id) do update set proof=excluded.proof,work_email=excluded.work_email,status='pending',created_at=now(); end $$;
create function public.decide_claim(p_id bigint,p_ok boolean,p_note text) returns void language plpgsql security definer set search_path='' as $$ declare c public.claims; p record; begin
  if not private.is_staff() then raise exception 'Not allowed.'; end if; if length(coalesce(trim(p_note),''))<5 then raise exception 'Write the reason for your decision.'; end if;
  select * into c from public.claims where id=p_id and status='pending' for update; if not found then raise exception 'This claim was already decided.'; end if; select name,slug,owner_id into p from public.products where id=c.product_id for update;
  if p_ok and p.owner_id is not null then raise exception 'This product already has an owner.'; end if;
  update public.claims set status=case when p_ok then 'approved' else 'rejected' end,note=p_note where id=p_id;
  if p_ok then update public.products set owner_id=c.user_id,verified_owner=true where id=c.product_id; end if;
  perform private.log(case when p_ok then 'claim_ok' else 'claim_no' end,'product',c.product_id::text,p_note);
  perform private.notify(c.user_id,case when p_ok then 'You now manage '||p.name else 'Your claim for '||p.name||' was not approved' end,p_note,case when p_ok then '/dashboard/products' else '/product/'||p.slug end,'claim:'||p_id||':'||c.created_at); end $$;
create function public.report_content(p_product uuid,p_reason text,p_details text) returns void language plpgsql security definer set search_path='' as $$ begin
  if p_product is not null and not private.is_visible(p_product) then raise exception 'Product not found.'; end if; if length(coalesce(trim(p_details),''))<10 then raise exception 'Please write a few more words.'; end if; if (select count(*) from public.reports where product_id is not distinct from p_product and created_at>now()-interval '1 hour')>=10 then return; end if;
  insert into public.reports(product_id,reporter_id,reason,details) values(p_product,auth.uid(),left(p_reason,80),left(p_details,2000)); end $$;

-- Customer messages
create function public.send_inquiry(p_product uuid,p_kind text,p_name text,p_email text,p_phone text,p_company text,p_message text) returns void language plpgsql security definer set search_path='' as $$
declare p record; i uuid; begin select id,name,slug,owner_id into p from public.products where id=p_product and status='published'; if not found or p.owner_id is null then raise exception 'This product is not taking messages on LaunchFiti yet.'; end if;
  if (select count(*) from public.inquiries where lower(email)=lower(p_email) and created_at>now()-interval '1 hour')>=5 or (select count(*) from public.inquiries where product_id=p_product and created_at>now()-interval '1 hour')>=40 then raise exception 'Too many messages were sent. Please try again later.'; end if;
  insert into public.inquiries(product_id,sender_id,kind,name,email,phone,company,message) values(p_product,auth.uid(),p_kind,trim(p_name),trim(p_email),nullif(trim(p_phone),''),nullif(trim(p_company),''),trim(p_message)) returning id into i;
  perform private.notify(p.owner_id,case p_kind when 'demo' then 'Demo request for ' when 'quote' then 'Quote request for ' else 'New customer message for ' end||p.name,trim(p_name)||' wrote: '||left(trim(p_message),400),'/dashboard/inquiries','inq:'||i); end $$;
create function public.update_inquiry(p_id uuid,p_status text,p_reply text default null) returns void language plpgsql security definer set search_path='' as $$ declare i record; begin
  select q.*,p.name pname,p.slug into i from public.inquiries q join public.products p on p.id=q.product_id where q.id=p_id and p.owner_id=auth.uid(); if not found then raise exception 'Message not found.'; end if;
  if length(trim(coalesce(p_reply,'')))>1 then if i.replied_at>now()-interval '1 minute' then raise exception 'Please wait a minute before replying again.'; end if;
    update public.inquiries set owner_reply=left(trim(p_reply),3000),replied_at=now(),status='contacted' where id=p_id;
    insert into public.email_outbox(to_email,subject,body,link,link_label,dedupe_key) values(i.email,'Reply from '||i.pname,left(trim(p_reply),3000),'/product/'||i.slug,'View '||i.pname,'inqr:'||p_id||':'||extract(epoch from now())::bigint);
    if i.sender_id is not null then insert into public.notifications(user_id,title,body,link) values(i.sender_id,'Reply from '||i.pname,left(p_reply,300),'/dashboard/sent'); end if;
  else update public.inquiries set status=p_status where id=p_id; end if; end $$;

-- Offers to buy a business. Nothing here moves money or ownership.
create function public.make_offer(p_product uuid,p_amount numeric,p_message text,p_timeline text,p_background text,p_phone text) returns uuid language plpgsql security definer set search_path='' as $$
declare u uuid:=private.need_user(); p record; l public.listings; o uuid; begin select id,name,owner_id into p from public.products where id=p_product and status='published'; select * into l from public.listings where product_id=p_product and is_active and sold_at is null;
  if p.id is null or l.product_id is null or p.owner_id is null then raise exception 'This business is not for sale right now.'; end if; if p.owner_id=u then raise exception 'You cannot make an offer on your own business.'; end if;
  if length(coalesce(trim(p_message),''))<10 then raise exception 'Please write a short message to the seller.'; end if; if p_amount is null or p_amount<=0 then raise exception 'Enter an amount in KSh.'; end if;
  if not l.negotiable and p_amount<l.asking_price then raise exception 'The seller has a fixed price of KSh %.',to_char(l.asking_price,'FM999,999,999,999'); end if;
  if (select count(*) from public.offers where buyer_id=u and created_at>now()-interval '1 day')>=10 then raise exception 'You have made many offers today. Please try again tomorrow.'; end if;
  if exists(select 1 from public.offers where product_id=p_product and buyer_id=u and status not in ('rejected','withdrawn','expired','completed','cancelled')) then raise exception 'You already have an open offer for this business. See it in your dashboard.'; end if;
  insert into public.offers(product_id,buyer_id,seller_id,amount,amount_by,timeline,buyer_background,phone) values(p_product,u,p.owner_id,p_amount,u,left(p_timeline,60),p_background,nullif(trim(p_phone),'')) returning id into o;
  insert into public.offer_events(offer_id,actor_id,action,amount,message) values(o,u,'offer',p_amount,trim(p_message));
  perform private.notify(p.owner_id,'New offer for '||p.name,'A buyer offered KSh '||to_char(p_amount,'FM999,999,999,999')||'.','/dashboard/offers/'||o,'offer:'||o); return o; end $$;
create function public.act_offer(p_offer uuid,p_action text,p_amount numeric default null,p_message text default null) returns void language plpgsql security definer set search_path='' as $$
declare u uuid:=private.need_user(); o public.offers; pn text; other uuid; seller boolean; ns public.offer_status; t text; e bigint; open boolean; begin
  select * into o from public.offers where id=p_offer and u in (buyer_id,seller_id) for update; if not found then raise exception 'Offer not found.'; end if;
  select name into pn from public.products where id=o.product_id; seller:=u=o.seller_id; other:=case when seller then o.buyer_id else o.seller_id end;
  if p_action='view' then if seller then update public.offers set seller_seen_at=now(),status=case when status='pending' then 'viewed' else status end where id=o.id; else update public.offers set buyer_seen_at=now() where id=o.id; end if; return; end if;
  open:=o.status in ('pending','viewed','discussion','counteroffer');
  if p_action='message' then if o.status in ('rejected','withdrawn','expired','cancelled') then raise exception 'This offer is closed.'; end if; if length(coalesce(trim(p_message),''))<1 then raise exception 'Write a message first.'; end if;
    if (select count(*) from public.offer_events where offer_id=o.id and actor_id=u and created_at>now()-interval '5 minutes')>=15 then raise exception 'You are sending messages too fast.'; end if;
    ns:=case when o.status in ('pending','viewed') and seller then 'discussion' else o.status end; t:='New message about '||pn;
  elsif p_action='counter' and open then if p_amount is null or p_amount<=0 then raise exception 'Enter an amount in KSh.'; end if; ns:='counteroffer'; t:='New counteroffer for '||pn; update public.offers set amount=p_amount,amount_by=u where id=o.id;
  elsif p_action='accept' and open then if o.amount_by=u then raise exception 'Wait for the other person to answer your amount.'; end if; ns:='accepted'; t:='Offer accepted for '||pn; p_amount:=o.amount;
  elsif p_action='reject' and open and seller then ns:='rejected'; t:='Offer not accepted for '||pn;
  elsif p_action='withdraw' and open and not seller then ns:='withdrawn'; t:='Offer withdrawn for '||pn;
  elsif p_action='due_diligence' and o.status='accepted' then ns:='due_diligence'; t:='Checks started for '||pn;
  elsif p_action='cancel' and o.status in ('accepted','due_diligence') then ns:='cancelled'; t:='Deal cancelled for '||pn;
  elsif p_action='complete' and seller and o.status in ('accepted','due_diligence') then ns:='completed'; t:=pn||' is marked as sold';
    update public.listings set sold_at=now(),is_active=false where product_id=o.product_id; update public.products set status='sold' where id=o.product_id;
    insert into public.offer_events(offer_id,actor_id,action,message) select id,null,'expired','This business was sold to another buyer.' from public.offers where product_id=o.product_id and id<>o.id and status not in ('rejected','withdrawn','expired','completed','cancelled');
    update public.offers set status='expired',updated_at=now() where product_id=o.product_id and id<>o.id and status not in ('rejected','withdrawn','expired','completed','cancelled');
  else raise exception 'That is not possible at this stage.'; end if;
  update public.offers set status=ns,updated_at=now(),buyer_seen_at=case when seller then buyer_seen_at else now() end,seller_seen_at=case when seller then now() else seller_seen_at end where id=o.id;
  insert into public.offer_events(offer_id,actor_id,action,amount,message) values(o.id,u,p_action,case when p_action in ('counter','accept') then p_amount end,nullif(trim(p_message),'')) returning id into e;
  perform private.notify(other,t,coalesce(left(p_message,300),case when p_action='counter' then 'New amount: KSh '||to_char(p_amount,'FM999,999,999,999') else 'Open LaunchFiti to see the details.' end),'/dashboard/offers/'||o.id,'oe:'||e); end $$;

-- Search with typo help and Kenyan phrases
create function public.search_products(q text default null,cat text default null,ptype text default null,pricing text default null,attrs text[] default null,for_sale boolean default null,in_county text default null,trial boolean default null,min_rating numeric default null,max_price numeric default null,verified boolean default null,featured boolean default null,sort text default 'new',lim int default 24,off int default 0)
returns table(id uuid,total bigint) language sql stable security invoker set search_path='' as $$
with nq as (select nullif(trim(regexp_replace(lower(coalesce(q,'')),'[^a-z0-9+ -]+',' ','g')),'') s),
syn as (select distinct c.id from nq, public.search_synonyms y join public.categories c on c.slug=y.category_slug where nq.s is not null and (position(y.phrase in nq.s)>0 or extensions.similarity(y.phrase,nq.s)>0.55)),
qc as (select id from syn union select c.id from public.categories c where c.parent_id in (select id from syn) union select c.id from nq,public.categories c where nq.s is not null and not c.archived and extensions.similarity(lower(c.name),nq.s)>0.5),
ct as (select c.id from public.categories c left join public.categories p on p.id=c.parent_id where c.slug=cat or p.slug=cat),
m as (select p.*, case when nq.s is null then 0 else
   ts_rank(p.search,websearch_to_tsquery('english',nq.s))*2 + extensions.word_similarity(nq.s,lower(p.name))*2 + case when exists(select 1 from public.product_categories pc where pc.product_id=p.id and pc.category_id in (select id from qc)) then 1 else 0 end end r
 from public.products p, nq where p.status='published' and (nq.s is null or p.search@@websearch_to_tsquery('english',nq.s) or p.search@@websearch_to_tsquery('simple',nq.s) or extensions.word_similarity(nq.s,lower(p.name))>0.45 or exists(select 1 from public.product_categories pc where pc.product_id=p.id and pc.category_id in (select id from qc)))
 and (cat is null or exists(select 1 from public.product_categories pc where pc.product_id=p.id and pc.category_id in (select id from ct)))
 and (ptype is null or p.product_type=ptype) and (pricing is null or p.pricing_model=pricing) and (attrs is null or p.attributes@>attrs)
 and (for_sale is null or exists(select 1 from public.listings l where l.product_id=p.id and l.is_active and l.sold_at is null)=for_sale)
 and (in_county is null or p.county=in_county) and (trial is null or p.free_trial=trial) and (min_rating is null or p.rating_avg>=min_rating) and (max_price is null or p.starting_price<=max_price) and (verified is null or p.verified_owner=verified) and (featured is null or p.is_featured=featured))
select m.id,count(*) over() from m order by case when (select s from nq) is not null and sort in ('new','best') then r end desc nulls last,
 case sort when 'trending' then trend_score when 'votes' then vote_count when 'views' then view_count when 'saves' then save_count when 'rating' then rating_avg end desc nulls last,
 case when sort='updated' then updated_at end desc nulls last, case when sort='price' then starting_price end asc nulls last, launched_at desc nulls last, m.id limit least(greatest(lim,1),60) offset greatest(off,0) $$;
create function public.suggest(q text) returns json language sql stable security invoker set search_path='' as $$
 select json_build_object('products',coalesce((select json_agg(x) from (select p.name,p.slug,p.tagline from public.search_products(q=>suggest.q,lim=>5) s join public.products p on p.id=s.id) x),'[]'),
 'categories',coalesce((select json_agg(y) from (select c.name,c.slug from public.categories c where not c.archived and (c.name ilike '%'||replace(replace(suggest.q,'%',''),'_','')||'%' or c.slug in (select category_slug from public.search_synonyms s where position(s.phrase in lower(suggest.q))>0 or extensions.similarity(s.phrase,lower(suggest.q))>0.55)) order by c.parent_id nulls first,c.sort limit 5) y),'[]')) where length(trim(q))>=2 $$;
create function public.category_counts() returns table(category_id int,n bigint) language sql stable security invoker set search_path='' as $$
 select coalesce(c.parent_id,c.id),count(distinct pc.product_id) from public.product_categories pc join public.products p on p.id=pc.product_id and p.status='published' join public.categories c on c.id=pc.category_id group by 1
 union all select c.id,count(*) from public.product_categories pc join public.products p on p.id=pc.product_id and p.status='published' join public.categories c on c.id=pc.category_id and c.parent_id is not null group by 1 $$;

-- Rankings count only votes made inside the period. Ties: the product that launched first wins.
create function private.rank_votes(f timestamptz,t timestamptz,n int) returns table(product_id uuid,votes bigint,pos bigint) language sql stable security definer set search_path='' as $$
 select v.product_id,count(*),row_number() over(order by count(*) desc,p.launched_at asc,p.id) from public.votes v join public.products p on p.id=v.product_id and p.status in ('published','sold') where v.created_at>=f and v.created_at<t group by v.product_id,p.launched_at,p.id order by 3 limit n $$;
create function public.ranking(kind text,lim int default 20) returns table(product_id uuid,votes bigint,pos bigint,starts timestamptz) language sql stable security definer set search_path='' as $$
 with s as (select date_trunc(case when kind in ('day','week','month','year') then kind else 'week' end,now() at time zone 'Africa/Nairobi') at time zone 'Africa/Nairobi' f) select r.product_id,r.votes,r.pos,s.f from s,private.rank_votes(s.f,now(),least(lim,50)) r $$;
create function private.close_period(kind text,anchor timestamptz default now()) returns void language plpgsql security definer set search_path='' as $$
declare t timestamp:=date_trunc(kind,anchor at time zone 'Africa/Nairobi'); f timestamp:=t-('1 '||kind)::interval; r record; w record; begin
 if exists(select 1 from public.awards a where a.kind=close_period.kind and a.period_start=f::date) then return; end if;
 for r in select * from private.rank_votes(f at time zone 'Africa/Nairobi',t at time zone 'Africa/Nairobi',5) loop
  insert into public.awards(kind,period_start,rank,product_id,votes) values(close_period.kind,f::date,r.pos,r.product_id,r.votes);
  if r.pos=1 then select name,slug,owner_id into w from public.products where id=r.product_id; perform private.notify(w.owner_id,w.name||' is Product of the '||initcap(close_period.kind),'Well done! You can now use the winner badge on your website.','/badges?product='||w.slug,'award:'||close_period.kind||':'||f::date); end if; end loop; end $$;
create function private.run_jobs() returns void language plpgsql security definer set search_path='' as $$ declare r record; begin
 for r in update public.products set status='published',launched_at=now() where status='scheduled' and launch_at<=now() returning id,name,slug,owner_id loop perform private.notify(r.owner_id,r.name||' is now live','Your product is on LaunchFiti. Share the link with your customers.','/product/'||r.slug,'live:'||r.id||':'||current_date); end loop;
 if extract(minute from now())::int%15<5 then update public.products p set trend_score=s.x from (select p2.id,(select count(*) from public.votes v where v.product_id=p2.id and v.created_at>now()-interval '7 days')*5+(select count(*) from public.bookmarks b where b.product_id=p2.id and b.created_at>now()-interval '7 days')*3+coalesce((select sum(d.views) from public.product_daily d where d.product_id=p2.id and d.day>current_date-7),0)*0.1 x from public.products p2 where p2.status='published') s where s.id=p.id and p.trend_score<>s.x; end if;
 perform private.close_period('day'); perform private.close_period('week'); perform private.close_period('month'); perform private.close_period('year');
 update public.offers set status='expired',updated_at=now() where status in ('pending','viewed') and updated_at<now()-interval '60 days';
 delete from public.product_hits where day<current_date-2; end $$;

create function public.track(p_product uuid,p_kind text,p_visitor text) returns void language plpgsql security definer set search_path='' as $$ declare d date:=(now() at time zone 'Africa/Nairobi')::date; begin
 if p_kind not in ('view','click','badge') or length(coalesce(p_visitor,''))<8 or not private.is_visible(p_product) then return; end if;
 insert into public.product_hits values(p_product,d,p_kind,left(p_visitor,64)) on conflict do nothing; if not found then return; end if;
 insert into public.product_daily(product_id,day,views,clicks,badge_visits) values(p_product,d,(p_kind='view')::int,(p_kind='click')::int,(p_kind='badge')::int) on conflict(product_id,day) do update set views=product_daily.views+excluded.views,clicks=product_daily.clicks+excluded.clicks,badge_visits=product_daily.badge_visits+excluded.badge_visits;
 if p_kind='view' then update public.products set view_count=view_count+1 where id=p_product; elsif p_kind='click' then update public.products set click_count=click_count+1 where id=p_product; end if; end $$;

create function public.subscribe(p_email text,p_interests text[] default '{}') returns void language plpgsql security definer set search_path='' as $$ declare s public.subscribers; begin
 if (select count(*) from public.subscribers where created_at>now()-interval '1 minute')>=60 then raise exception 'Please try again in a minute.'; end if;
 insert into public.subscribers(email,interests) values(lower(trim(p_email)),p_interests[1:12]) on conflict(email) do update set interests=excluded.interests returning * into s;
 if (s.confirmed_at is null or s.unsubscribed_at is not null) and (s.last_sent_at is null or s.last_sent_at<now()-interval '10 minutes') then update public.subscribers set last_sent_at=now() where id=s.id;
  insert into public.email_outbox(to_email,subject,body,link,link_label) values(s.email,'Confirm your LaunchFiti Weekly subscription','Press the button to confirm that you want LaunchFiti Weekly. If you did not ask for this, ignore this email.','/newsletter/confirm?token='||s.token,'Confirm my email'); end if; end $$;
create function public.confirm_subscription(p_token uuid) returns boolean language plpgsql security definer set search_path='' as $$ begin update public.subscribers set confirmed_at=coalesce(confirmed_at,now()),unsubscribed_at=null where token=p_token; return found; end $$;
create function public.unsubscribe(p_token uuid) returns boolean language plpgsql security definer set search_path='' as $$ begin update public.subscribers set unsubscribed_at=now() where token=p_token; return found; end $$;
create function public.read_notifications() returns void language sql security definer set search_path='' as $$ update public.notifications set read_at=now() where user_id=auth.uid() and read_at is null $$;
create function public.merge_category(p_from int,p_to int) returns void language plpgsql security definer set search_path='' as $$ begin if not private.is_admin() then raise exception 'Not allowed.'; end if; if p_from=p_to then raise exception 'Choose two different categories.'; end if;
 insert into public.product_categories(product_id,category_id,is_main) select product_id,p_to,false from public.product_categories where category_id=p_from on conflict do nothing; 
 create temp table _m on commit drop as select product_id from public.product_categories where category_id=p_from and is_main; delete from public.product_categories where category_id=p_from; update public.product_categories set is_main=true where category_id=p_to and product_id in (select product_id from _m);
 update public.categories set parent_id=p_to where parent_id=p_from and id<>p_to; update public.categories set archived=true,merged_into=p_to where id=p_from; perform private.log('merge','category',p_from::text,'into '||p_to); end $$;
create function public.delete_my_account() returns void language plpgsql security definer set search_path='' as $$ declare u uuid:=auth.uid(); begin if u is null then raise exception 'Please log in first.'; end if;
 if exists(select 1 from public.user_roles where user_id=u and role='superadmin') and (select count(*) from public.user_roles where role='superadmin')=1 then raise exception 'You are the only super admin. Add another one first.'; end if;
 update public.products set status='unpublished' where owner_id=u and status in ('published','scheduled','pending'); delete from public.products where owner_id=u and status='draft'; update public.inquiries set name='Deleted user',email='deleted@deleted.invalid',phone=null where sender_id=u; delete from auth.users where id=u; end $$;
create function public.admin_overview() returns json language plpgsql stable security definer set search_path='' as $$ begin if not private.is_staff() then raise exception 'Not allowed.'; end if; return json_build_object('users',(select count(*) from public.profiles),'products',(select count(*) from public.products where status='published'),'pending',(select count(*) from public.products where status='pending'),'edited',(select count(*) from public.products where edited_since_review),'claims',(select count(*) from public.claims where status='pending'),'reports',(select count(*) from public.reports where status='open'),'offers',(select count(*) from public.offers),'inquiries',(select count(*) from public.inquiries),'subscribers',(select count(*) from public.subscribers where confirmed_at is not null and unsubscribed_at is null),'emails_queued',(select count(*) from public.email_outbox where status in ('queued','sending')),'emails_failed',(select count(*) from public.email_outbox where status='failed')); end $$;
create function public.suspicious_votes() returns table(user_id uuid,username text,joined timestamptz,actions bigint,products bigint) language plpgsql stable security definer set search_path='' as $$ begin if not private.is_staff() then raise exception 'Not allowed.'; end if;
 return query select l.user_id,p.username,p.created_at,count(*),count(distinct l.product_id) from public.vote_log l left join public.profiles p on p.id=l.user_id where l.created_at>now()-interval '7 days' group by 1,2,3 having count(*)>=20 or (count(*)>=3 and p.created_at>now()-interval '1 day') order by 4 desc limit 50; end $$;
create function public.remove_votes(p_user uuid,p_reason text) returns int language plpgsql security definer set search_path='' as $$ declare n int; ids uuid[]; begin if not private.is_admin() then raise exception 'Not allowed.'; end if; if length(coalesce(trim(p_reason),''))<5 then raise exception 'Please give a reason.'; end if;
 with d as (delete from public.votes where user_id=p_user returning product_id) select array_agg(product_id),count(*) into ids,n from d; update public.products p set vote_count=(select count(*) from public.votes v where v.product_id=p.id) where p.id=any(ids); perform private.log('remove_votes','user',p_user::text,p_reason); return n; end $$;
create function public.set_role(p_username text,p_role text) returns void language plpgsql security definer set search_path='' as $$ declare i uuid; begin if not private.is_super() then raise exception 'Only super admins can change roles.'; end if; select id into i from public.profiles where username=p_username; if i is null then raise exception 'No user with that username.'; end if; if i=auth.uid() then raise exception 'You cannot change your own role.'; end if;
 delete from public.user_roles where user_id=i; if p_role<>'none' then insert into public.user_roles values(i,p_role::public.app_role); end if; perform private.log('role:'||p_role,'user',i::text); end $$;
-- Used only by the website server, with the secret key
create function public.take_emails(n int) returns setof public.email_outbox language sql security definer set search_path='' as $$ update public.email_outbox set status='sending',attempts=attempts+1,next_try_at=now()+interval '10 minutes' where id in (select id from public.email_outbox where (status='queued' or status='sending') and next_try_at<=now() and attempts<6 order by id limit n for update skip locked) returning * $$;

-- Who may call what
revoke execute on all functions in schema public from public, anon, authenticated;
revoke execute on all functions in schema private from public, anon, authenticated;
grant execute on function private.is_staff(),private.is_admin(),private.is_super(),private.visible(public.product_status),private.owns(uuid),private.is_visible(uuid) to anon,authenticated;
grant execute on function public.search_products,public.suggest,public.category_counts,public.ranking,public.track,public.subscribe,public.confirm_subscription,public.unsubscribe,public.send_inquiry,public.report_content to anon,authenticated;
grant execute on function public.toggle_vote,public.toggle_save,public.add_review,public.add_comment,public.hide_content,public.submit_product,public.owner_set_status,public.moderate_product,public.moderate_revenue,public.claim_product,public.decide_claim,public.update_inquiry,public.make_offer,public.act_offer,public.read_notifications,public.merge_category,public.delete_my_account,public.admin_overview,public.suspicious_votes,public.remove_votes,public.set_role to authenticated;
grant execute on all functions in schema public to service_role;
alter default privileges in schema public revoke execute on functions from public, anon, authenticated;

create extension if not exists pg_cron;
select cron.schedule('launchfiti-jobs','*/5 * * * *','select private.run_jobs()');
create function public.upcoming() returns table(name text,tagline text,launch_at timestamptz) language sql stable security definer set search_path='' as $$ select p.name,p.tagline,p.launch_at from public.products p where p.status='scheduled' and p.launch_at>now() order by p.launch_at limit 50 $$;
revoke execute on function public.upcoming() from public; grant execute on function public.upcoming() to anon, authenticated, service_role;
