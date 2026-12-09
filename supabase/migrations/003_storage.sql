-- Storage bucket for business logos and promotion photos.
-- Files live at businesses/<business_id>/...; only that business's owner can write there.
insert into storage.buckets (id, name, public)
values ('business-assets', 'business-assets', true)
on conflict (id) do update set public = true;

drop policy if exists "Public read business assets" on storage.objects;
create policy "Public read business assets" on storage.objects
  for select using (bucket_id = 'business-assets');

drop policy if exists "Owners upload business assets" on storage.objects;
create policy "Owners upload business assets" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'business-assets'
    and (storage.foldername(name))[1] = 'businesses'
    and exists (select 1 from public.businesses b
                where b.id::text = (storage.foldername(name))[2] and b.owner_id = auth.uid())
  );

drop policy if exists "Owners update business assets" on storage.objects;
create policy "Owners update business assets" on storage.objects
  for update to authenticated using (
    bucket_id = 'business-assets'
    and exists (select 1 from public.businesses b
                where b.id::text = (storage.foldername(name))[2] and b.owner_id = auth.uid())
  );

drop policy if exists "Owners delete business assets" on storage.objects;
create policy "Owners delete business assets" on storage.objects
  for delete to authenticated using (
    bucket_id = 'business-assets'
    and exists (select 1 from public.businesses b
                where b.id::text = (storage.foldername(name))[2] and b.owner_id = auth.uid())
  );
