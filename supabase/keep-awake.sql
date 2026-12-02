-- Local Listings: keep-awake heartbeat.
-- Free Supabase projects pause after 7 days without real activity. A read that
-- returns no rows (what the daily check used to do) did not count, so the
-- project paused anyway on 2026-12-02. This gives the daily check a tiny
-- *write* to do instead: it bumps one timestamp in one row.
--
-- Paste this into Supabase → SQL Editor → New query, then tap Run. Safe to run
-- more than once.

create table if not exists public.keep_awake (
  id int primary key default 1 check (id = 1),
  last_ping timestamptz not null default now(),
  pings bigint not null default 0
);

-- Nobody can touch the table directly; only the function below writes to it.
alter table public.keep_awake enable row level security;
revoke all on public.keep_awake from anon, authenticated;

create or replace function public.keep_awake()
returns timestamptz
language sql
security definer
set search_path = public
as $$
  insert into public.keep_awake (id, last_ping, pings) values (1, now(), 1)
  on conflict (id) do update set last_ping = now(), pings = public.keep_awake.pings + 1
  returning last_ping;
$$;

revoke all on function public.keep_awake() from public;
grant execute on function public.keep_awake() to anon;

-- Make the API notice the new function right away.
notify pgrst, 'reload schema';
