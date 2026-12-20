-- Вставьте весь этот текст в Supabase -> SQL Editor -> Run
create extension if not exists pgcrypto;

create table if not exists ads(
  id uuid primary key default gen_random_uuid(),
  created timestamptz not null default now(),
  token text not null,
  reports int not null default 0,
  data jsonb not null
);
create table if not exists reviews(
  id uuid primary key default gen_random_uuid(),
  created timestamptz not null default now(),
  data jsonb not null
);

alter table ads enable row level security;
alter table reviews enable row level security;

drop policy if exists "ads insert" on ads;
create policy "ads insert" on ads for insert to anon with check (true);
drop policy if exists "reviews read" on reviews;
create policy "reviews read" on reviews for select to anon using (true);
drop policy if exists "reviews insert" on reviews;
create policy "reviews insert" on reviews for insert to anon with check (true);

-- публичный вид без секретного токена
create or replace view ads_public as select id, created, reports, data from ads;

grant usage on schema public to anon;
grant insert on ads to anon;
grant select, insert on reviews to anon;
grant select on ads_public to anon;

create or replace function take_seat(p_id uuid) returns void
language sql security definer set search_path=public as $$
  update ads set data=jsonb_set(data,'{seats}',to_jsonb(greatest(coalesce((data->>'seats')::int,0)-1,0)))
  where id=p_id and data->>'kind'='driver'
$$;
create or replace function delete_ad(p_id uuid, p_token text) returns void
language sql security definer set search_path=public as $$
  delete from ads where id=p_id and token=p_token
$$;
create or replace function report_ad(p_id uuid) returns void
language sql security definer set search_path=public as $$
  update ads set reports=reports+1 where id=p_id
$$;

revoke execute on function take_seat(uuid), delete_ad(uuid,text), report_ad(uuid) from public;
grant execute on function take_seat(uuid), delete_ad(uuid,text), report_ad(uuid) to anon;
