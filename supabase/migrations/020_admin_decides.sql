-- Admin has the final decision: any product can be launched now or given a new date, whatever its status is.
create or replace function public.set_launch(p_id uuid,p_at timestamptz default null) returns void language plpgsql security definer set search_path='' as $$
declare p public.products; w text; now_ boolean; begin
  if not private.is_admin() then raise exception 'Only admins can change the launch.'; end if;
  select * into p from public.products where id=p_id for update; if not found then raise exception 'Product not found.'; end if;
  now_:=p_at is null or p_at<=now();
  if now_ then
    if p.status='published' then return; end if;
    update public.products set status='published',launched_at=now(),launch_at=now(),submitted_at=coalesce(submitted_at,now()),review_note=null,edited_since_review=false where id=p_id;
    perform private.log('launch_now','product',p_id::text,'Was '||p.status);
    perform private.notify(p.owner_id,p.name||' is now live',case when p.status in ('scheduled','pending') then 'Your product is on LaunchFiti.' else 'Our team published it for you.' end||' Share the link with your customers.','/product/'||p.slug,'live:'||p_id||':'||extract(epoch from now())::bigint);
  else
    if p_at is not distinct from p.launch_at and p.status in ('scheduled','pending') then return; end if;
    -- A waiting product keeps waiting for the review. Any other product is planned for the new day, and is not public until then.
    update public.products set launch_at=p_at,status=case when status='pending' then status else 'scheduled'::public.product_status end,submitted_at=coalesce(submitted_at,now()),review_note=null where id=p_id;
    w:=to_char(p_at at time zone 'Africa/Nairobi','FMDD Mon YYYY at HH24:MI');
    perform private.log('launch_date','product',p_id::text,w||'. Was '||p.status);
    perform private.notify(p.owner_id,'New launch date for '||p.name,case when p.status='pending' then 'If we approve it, it will go live on ' else 'It will go live on ' end||w||' East Africa Time.','/dashboard/products/'||p_id||'/status','date:'||p_id||':'||extract(epoch from now())::bigint);
  end if; end $$;
-- Approve works for every product that is not live or planned yet
do $$ declare d text; n text; begin
  d:=pg_get_functiondef('public.moderate_product(uuid,text,text)'::regprocedure);
  n:=replace(d,'if p.status not in (''pending'',''suspended'',''rejected'',''changes_requested'') then raise exception ''Only products waiting for review can be approved.''; end if;','if p.status in (''published'',''scheduled'') then return; end if; if p.status not in (''pending'',''suspended'',''rejected'',''changes_requested'') and not private.is_admin() then raise exception ''Only products waiting for review can be approved.''; end if;');
  if n=d then raise exception 'moderate_product has changed. Check this file first.'; end if; execute n;
end $$;
