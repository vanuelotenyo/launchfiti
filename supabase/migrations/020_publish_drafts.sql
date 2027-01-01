-- Admins can publish or plan a draft for its owner, if the basic details are there. Other rules stay the same.
create or replace function public.set_launch(p_id uuid,p_at timestamptz default null) returns void language plpgsql security definer set search_path='' as $$
declare p public.products; w text; d boolean; begin
  if not private.is_admin() then raise exception 'Only admins can change the launch.'; end if;
  select * into p from public.products where id=p_id for update; if not found then raise exception 'Product not found.'; end if;
  if p.status not in ('scheduled','pending','draft') then raise exception '% cannot be launched from here. Only drafts, waiting and scheduled products can.',p.name; end if;
  d:=p.status='draft';
  if d then w:=concat_ws(', ',case when length(trim(p.tagline))<10 then 'a one-line summary' end,case when length(regexp_replace(p.description,'<[^>]+>','','g'))<60 then 'a longer description' end,
      case when p.website_url is null and p.demo_url is null and p.repo_url is null then 'a link' end,case when not exists(select 1 from public.product_categories where product_id=p_id) then 'a category' end);
    if w<>'' then raise exception '% is not ready. Press the pen and add: %.',p.name,w; end if; end if;
  if p_at is null then
    update public.products set status='published',launched_at=now(),launch_at=now(),submitted_at=coalesce(submitted_at,now()),review_note=null,edited_since_review=false where id=p_id;
    perform private.log('launch_now','product',p_id::text,case when d then 'From a draft' end);
    perform private.notify(p.owner_id,p.name||' is now live',case when d then 'Our team published it for you. Share the link with your customers.' else 'Your product is on LaunchFiti. Share the link with your customers.' end,'/product/'||p.slug,'live:'||p_id||':'||current_date);
  else
    if p_at<=now() then raise exception 'Choose a time in the future, or press Launch now.'; end if;
    if p_at>now()+interval '180 days' then raise exception 'Choose a launch date within 6 months.'; end if;
    if p_at is not distinct from p.launch_at and not d then return; end if;
    update public.products set launch_at=p_at,status=case when d then 'scheduled'::public.product_status else status end,submitted_at=coalesce(submitted_at,now()) where id=p_id;
    w:=to_char(p_at at time zone 'Africa/Nairobi','FMDD Mon YYYY at HH24:MI');
    perform private.log('launch_date','product',p_id::text,w);
    perform private.notify(p.owner_id,'New launch date for '||p.name,case when p.status='pending' then 'If we approve it, it will go live on ' else 'It will go live on ' end||w||' East Africa Time.','/dashboard/products/'||p_id||'/status','date:'||p_id||':'||extract(epoch from now())::bigint);
  end if; end $$;
