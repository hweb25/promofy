-- ============================================
-- 010: fix logo and promotion photo uploads
-- ============================================
-- The policies in 003 used the bare column "name" inside a sub-query on
-- public.businesses. There, "name" means the business's name, not the
-- uploaded file's path, so the check never matched and every upload failed
-- with "new row violates row-level security policy".
-- These versions read the file path explicitly (objects.name).
-- Files live at businesses/<business_id>/...; only that business's owner
-- can add, replace or delete them. Anyone can view them (public bucket).

insert into storage.buckets (id, name, public)
values ('business-assets', 'business-assets', true)
on conflict (id) do update set public = true;

create or replace function public.owns_business_folder(p_path text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
    select split_part(p_path, '/', 1) = 'businesses'
       and exists (
           select 1 from public.businesses b
           where b.id::text = split_part(p_path, '/', 2)
             and b.owner_id = auth.uid()
       );
$$;

revoke all on function public.owns_business_folder(text) from public;
grant execute on function public.owns_business_folder(text) to authenticated;

drop policy if exists "Public read business assets" on storage.objects;
create policy "Public read business assets" on storage.objects
  for select using (bucket_id = 'business-assets');

drop policy if exists "Owners upload business assets" on storage.objects;
create policy "Owners upload business assets" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'business-assets' and public.owns_business_folder(objects.name));

drop policy if exists "Owners update business assets" on storage.objects;
create policy "Owners update business assets" on storage.objects
  for update to authenticated
  using (bucket_id = 'business-assets' and public.owns_business_folder(objects.name))
  with check (bucket_id = 'business-assets' and public.owns_business_folder(objects.name));

drop policy if exists "Owners delete business assets" on storage.objects;
create policy "Owners delete business assets" on storage.objects
  for delete to authenticated
  using (bucket_id = 'business-assets' and public.owns_business_folder(objects.name));
