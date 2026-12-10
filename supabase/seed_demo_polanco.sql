-- Promofy demo places around Polanco, Mexico City
-- 5 places around central Polanco (Masaryk / Parque Lincoln) and
-- 4 around Escuela de Natación Club Cañada – Polanco (Lago Alberto 320, Parques Polanco).
-- All businesses are fictional and belong to one placeholder owner with no password
-- (nobody can sign in as it). Safe to run more than once.
-- To remove everything later:
--   delete from auth.users where id = 'd3110000-0000-4000-8000-000000000001';

begin;

-- 1. Placeholder owner (the signup trigger creates its profile)
insert into auth.users (instance_id, id, aud, role, email, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values ('00000000-0000-0000-0000-000000000000', 'd3110000-0000-4000-8000-000000000001',
        'authenticated', 'authenticated', 'demo-places@promofy.invalid',
        '{"provider":"email","providers":["email"]}',
        '{"full_name":"Promofy Demo","role":"business_owner"}', now(), now())
on conflict (id) do nothing;

insert into profiles (id, full_name, role)
values ('d3110000-0000-4000-8000-000000000001', 'Promofy Demo', 'business_owner')
on conflict (id) do nothing;

-- 2. Start clean (re-running replaces the demo data)
delete from businesses where owner_id = 'd3110000-0000-4000-8000-000000000001';

-- 3. Businesses + one live promotion each
with b(name, category, descr, addr, lat, lng, radius,
       p_title, p_desc, d_type, d_value, orig, t_start, t_end) as (
  values
  -- Around central Polanco
  ('Café Lincoln', 'cafe', 'Specialty coffee next to Parque Lincoln.', 'Emilio Castelar 135, Polanco', 19.4318, -99.1962, 150,
   '20% off all lattes', 'Any latte, any size. Show the code at the counter.', 'percentage', 20, null, null, null),
  ('Taquería Masaryk', 'restaurant', 'Street-style tacos al pastor.', 'Av. Presidente Masaryk 250, Polanco', 19.4317, -99.1925, 150,
   '2x1 tacos al pastor', 'Buy one order of tacos al pastor, get the second free.', 'bogo', null, 95, null, null),
  ('Panadería Arquímedes', 'bakery', 'Fresh bread and conchas every morning.', 'Arquímedes 120, Polanco', 19.4340, -99.1905, 120,
   '15% off pan dulce', 'Discount on all sweet bread before noon.', 'percentage', 15, null, '07:00', '12:00'),
  ('Bar Horacio', 'bar', 'Cocktails and mezcal on Horacio.', 'Horacio 520, Polanco', 19.4298, -99.1898, 200,
   'Happy hour: 30% off cocktails', 'Every day from 6 pm to 9 pm.', 'percentage', 30, null, '18:00', '21:00'),
  ('Sushi Homero', 'restaurant', 'Rolls, nigiri and bowls.', 'Homero 330, Polanco', 19.4355, -99.1940, 150,
   '$100 MXN off your order', 'On orders over $400 MXN.', 'fixed', 100, 400, null, null),
  -- Around Club Cañada Polanco (Lago Alberto 320)
  ('Smoothie Bar Lago Alberto', 'cafe', 'Smoothies and protein shakes after your swim.', 'Lago Alberto 300, Granada', 19.4410, -99.1860, 150,
   '25% off after your swim', 'Any smoothie or protein shake.', 'percentage', 25, null, null, null),
  ('Pizzería Granada', 'restaurant', 'Wood-fired pizza by the slice.', 'Lago Alberto 280, Granada', 19.4395, -99.1846, 150,
   'Free drink with any pizza', 'One soft drink or agua fresca with any whole pizza.', 'free_item', null, null, null, null),
  ('Food Truck Ejército', 'food_truck', 'Burgers and fries near Parques Polanco.', 'Av. Ejército Nacional 1100, Granada', 19.4382, -99.1872, 200,
   '20% off combos', 'Any burger combo.', 'percentage', 20, null, '12:00', '22:00'),
  ('Repostería Parques', 'bakery', 'Cakes, cookies and kids'' treats.', 'Lago Alberto 350, Granada', 19.4415, -99.1842, 120,
   '2x1 cookies', 'Buy one cookie, get one free.', 'bogo', null, 45, null, null)
),
new_b as (
  insert into businesses (owner_id, name, description, category, address_line1, city, state, postal_code, country,
                          location, geofence_radius_meters, subscription_tier, is_verified, is_active)
  select 'd3110000-0000-4000-8000-000000000001', name, descr || ' (demo)', category::business_category, addr,
         'Ciudad de México', 'CDMX', case when lat > 19.437 then '11520' else '11560' end, 'MX',
         st_setsrid(st_makepoint(lng, lat), 4326)::geography, radius, 'premium', true, true
  from b
  returning id, name
)
insert into promotions (business_id, title, description, discount_type, discount_value, original_price,
                        status, starts_at, ends_at, active_time_start, active_time_end, max_per_user)
select nb.id, b.p_title, b.p_desc, b.d_type, b.d_value, b.orig,
       'active', now() - interval '1 hour', now() + interval '90 days',
       b.t_start::time, b.t_end::time, 1
from new_b nb join b on b.name = nb.name;


-- 4. Real photos (free Unsplash photos): cover + logo per place, one photo per deal
with ph(name, cover, logo, promo) as (
  values
  ('Café Lincoln',              '1593443320739-77f74939d0da', '1541167760496-1628856ab772', '1541167760496-1628856ab772'),
  ('Taquería Masaryk',          '1660180750968-4fbc84789a96', '1582234372722-50d7ccc30ebd', '1582234372722-50d7ccc30ebd'),
  ('Panadería Arquímedes',      '1608198093002-ad4e005484ec', '1617859047277-9f47d2bd9696', '1617859047277-9f47d2bd9696'),
  ('Bar Horacio',               '1566417713940-fe7c737a9ef2', '1597241693839-07d7fb803af1', '1597241693839-07d7fb803af1'),
  ('Sushi Homero',              '1553621042-f6e147245754',    '1611143669185-af224c5e3252', '1611143669185-af224c5e3252'),
  ('Smoothie Bar Lago Alberto', '1627308594190-a057cd4bfac8', '1703668956608-e2693e00754b', '1703668956608-e2693e00754b'),
  ('Pizzería Granada',          '1579751626657-72bc17010498', '1571997478779-2adcbbe9ab2f', '1571997478779-2adcbbe9ab2f'),
  ('Food Truck Ejército',       '1561758033-d89a9ad46330',    '1551782450-a2132b4ba21d',    '1551782450-a2132b4ba21d'),
  ('Repostería Parques',        '1499636136210-6f4ee915583e', '1558961363-fa8fdf82db35',    '1558961363-fa8fdf82db35')
),
upd as (
  update businesses b
     set cover_image_url = 'https://images.unsplash.com/photo-' || ph.cover || '?auto=format&fit=crop&q=80&w=1200',
         logo_url        = 'https://images.unsplash.com/photo-' || ph.logo  || '?auto=format&fit=crop&q=80&w=240&h=240'
    from ph
   where b.name = ph.name and b.owner_id = 'd3110000-0000-4000-8000-000000000001'
  returning b.id, ph.promo
)
update promotions p
   set image_url = 'https://images.unsplash.com/photo-' || upd.promo || '?auto=format&fit=crop&q=80&w=1000'
  from upd
 where p.business_id = upd.id;

commit;

-- Check: should list 9 demo promotions
select b.name, p.title, st_y(b.location::geometry) as lat, st_x(b.location::geometry) as lng
from promotions p join businesses b on b.id = p.business_id
where b.owner_id = 'd3110000-0000-4000-8000-000000000001'
order by b.name;
