-- Launch dates. Owners choose tomorrow or later. Only admins can choose today, change the date after that, or launch a product now.
do $$ declare d text; n text; begin
  d:=pg_get_functiondef('private.guard_product()'::regprocedure);
  n:=replace(d,'new.slug:=old.slug; new.launch_at:=old.launch_at;','new.slug:=old.slug;');
  if n=d then raise exception 'guard_product has changed. Check this file first.'; end if; d:=n;
  n:=replace(d,'new.source_url:=old.source_url;','new.source_url:=old.source_url; new.launch_at:=old.launch_at;');
  if n=d then raise exception 'guard_product has changed. Check this file first.'; end if; d:=n;
  n:=replace(d,'new.status:=''draft'';','new.status:=''draft''; new.launch_at:=null;');
  if n=d then raise exception 'guard_product has changed. Check this file first.'; end if; execute n;
  d:=pg_get_functiondef('public.submit_product(uuid,timestamptz)'::regprocedure);
  n:=replace(d,'if p_launch is not null and p_launch>now()+interval','if p_launch is not null and not private.is_admin() and (p_launch at time zone ''Africa/Nairobi'')::date<=(now() at time zone ''Africa/Nairobi'')::date then raise exception ''Choose tomorrow or a later day.''; end if;
  if p_launch is not null and p_launch>now()+interval');
  if n=d then raise exception 'submit_product has changed. Check this file first.'; end if; execute n;
end $$;
-- p_at empty: launch now. With a date: change the day and time.
create function public.set_launch(p_id uuid,p_at timestamptz default null) returns void language plpgsql security definer set search_path='' as $$
declare p public.products; w text; begin
  if not private.is_admin() then raise exception 'Only admins can change the launch.'; end if;
  select * into p from public.products where id=p_id for update; if not found then raise exception 'Product not found.'; end if;
  if p.status not in ('scheduled','pending') then raise exception 'Only products that are waiting or scheduled can be changed.'; end if;
  if p_at is null then
    update public.products set status='published',launched_at=now(),launch_at=now(),review_note=null,edited_since_review=false where id=p_id;
    perform private.log('launch_now','product',p_id::text,null);
    perform private.notify(p.owner_id,p.name||' is now live','Your product is on LaunchFiti. Share the link with your customers.','/product/'||p.slug,'live:'||p_id||':'||current_date);
  else
    if p_at<=now() then raise exception 'Choose a time in the future, or press Launch now.'; end if;
    if p_at>now()+interval '180 days' then raise exception 'Choose a launch date within 6 months.'; end if;
    if p_at is not distinct from p.launch_at then return; end if;
    update public.products set launch_at=p_at where id=p_id;
    w:=to_char(p_at at time zone 'Africa/Nairobi','FMDD Mon YYYY at HH24:MI');
    perform private.log('launch_date','product',p_id::text,w);
    perform private.notify(p.owner_id,'New launch date for '||p.name,case when p.status='pending' then 'If we approve it, it will go live on ' else 'It will go live on ' end||w||' East Africa Time.','/dashboard/products/'||p_id||'/status','date:'||p_id||':'||extract(epoch from now())::bigint);
  end if; end $$;
revoke execute on function public.set_launch(uuid,timestamptz) from public,anon;
grant execute on function public.set_launch(uuid,timestamptz) to authenticated;
