-- =============================================================
-- Demo activity for the Estadísticas page (demo stores ONLY)
-- =============================================================
-- Adds 90 days of sample activity to every demo store, so the stats
-- pages show what they look like with use: notifications sent,
-- opened, deals viewed, coupons claimed and used in the store.
-- Busier on Friday to Sunday, with lunch and dinner peaks.
--
-- Demo stores = stores of the "Promofy Demo" seed accounts, or the
-- ones moved from them with move_demo_stores_to_me.sql. Stores of
-- real accounts never get sample data.
--
-- Every row is tagged metadata = {"demo": true}. Running this again
-- replaces the sample data. To remove it all:
--   delete from public.analytics_events where metadata->>'demo' = 'true';
--
-- Supabase → SQL Editor → paste all of this → Run. Takes a minute.
-- =============================================================

create schema if not exists private;
create table if not exists private.demo_store_owners (
    business_id    uuid primary key references public.businesses(id) on delete cascade,
    original_owner uuid not null,
    moved_to       uuid not null,
    moved_at       timestamptz not null default now()
);

delete from public.analytics_events where metadata->>'demo' = 'true';

with stores as (
    select b.id as bid,
           0.4 + random() * 1.2 as f,   -- some stores are busier than others
           (select array_agg(p.id) from public.promotions p where p.business_id = b.id) as promos
      from public.businesses b
     where b.owner_id::text like 'd3110000-0000-4000-8000-%'
        or b.id in (select business_id from private.demo_store_owners)
),
days as (
    select s.*, d::date as day,
           case when extract(isodow from d) in (5, 6, 7) then 1.35 else 1.0 end as wk
      from stores s, generate_series(current_date - 89, current_date, interval '1 day') d
),
f1 as (select *, round(f * wk * (2 + random() * 4))::int as sent from days),
f2 as (select *, round(sent * (0.35 + random() * 0.20))::int as opened from f1),
f3 as (select *, round(opened * (0.70 + random() * 0.20) + f * wk * random() * 4)::int as viewed from f2),
f4 as (select *, round(viewed * (0.12 + random() * 0.13))::int as claimed from f3),
f5 as (select *, round(claimed * (0.55 + random() * 0.25))::int as redeemed from f4),
rows as (
    select f5.bid, t.ev, f5.promos,
           f5.day
             + make_interval(hours => (array[9,10,11,12,13,13,14,14,14,15,16,17,18,19,19,20,20,21,22])[1 + floor(random() * 19)::int],
                             mins  => floor(random() * 60)::int,
                             secs  => floor(random() * 60)::int) as at
      from f5
     cross join lateral (values ('notification_sent', f5.sent), ('notification_opened', f5.opened),
                                ('promotion_viewed', f5.viewed), ('offer_claimed', f5.claimed),
                                ('offer_redeemed', f5.redeemed)) as t(ev, n)
     cross join lateral generate_series(1, t.n) as i
)
insert into public.analytics_events (business_id, event_type, promotion_id, metadata, created_at)
select bid, ev,
       promos[1 + floor(random() * coalesce(array_length(promos, 1), 1))::int],
       '{"demo": true}'::jsonb,
       at
  from rows
 where at <= now();

-- Check: sample rows per type.
select event_type, count(*) from public.analytics_events
 where metadata->>'demo' = 'true' group by 1 order by 2 desc;
