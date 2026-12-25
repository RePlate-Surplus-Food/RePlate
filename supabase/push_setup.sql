-- Run once in the Supabase dashboard (SQL Editor) when turning on push alerts.
-- Safe to run again. NOT YET TESTED against the live database.

create table if not exists public.device_tokens (
  token       text primary key,
  user_id     uuid not null references public.profiles(id) on delete cascade,
  environment text not null default 'production' check (environment in ('sandbox', 'production')),
  updated_at  timestamptz not null default now()
);
create index if not exists idx_device_tokens_user on public.device_tokens(user_id);

alter table public.device_tokens enable row level security;

drop policy if exists device_tokens_own on public.device_tokens;
create policy device_tokens_own on public.device_tokens
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- A phone belongs to whoever signed in on it last.
create or replace function public.register_device(p_token text, p_environment text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Not signed in';
  end if;
  insert into public.device_tokens (token, user_id, environment, updated_at)
  values (p_token, auth.uid(), p_environment, now())
  on conflict (token) do update
    set user_id = excluded.user_id, environment = excluded.environment, updated_at = now();
end $$;

revoke all on function public.register_device(text, text) from public, anon;
grant execute on function public.register_device(text, text) to authenticated;

-- Remembers who cancelled an order, so only the other side is told.
alter table public.orders add column if not exists cancelled_by uuid;

create or replace function public.note_who_cancelled()
returns trigger
language plpgsql
as $$
begin
  if new.status = 'cancelled' and old.status is distinct from new.status then
    new.cancelled_by := auth.uid();
  end if;
  return new;
end $$;

drop trigger if exists trg_note_who_cancelled on public.orders;
create trigger trg_note_who_cancelled
  before update on public.orders
  for each row execute function public.note_who_cancelled();
