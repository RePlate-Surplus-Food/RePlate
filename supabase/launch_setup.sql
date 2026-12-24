-- Run once in the Supabase dashboard: SQL Editor → New query → paste → Run.
-- Run reserve_stock.sql the same way. Both are safe to run again.
-- NOT YET TESTED against the live database.

-- 1) Lets someone delete their own account (the app's "Delete Account" button).
--    Their profile, restaurant, listings and orders go with it.
create or replace function public.delete_account()
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  if auth.uid() is null then
    raise exception 'Not signed in';
  end if;
  delete from auth.users where id = auth.uid();
end $$;

revoke all on function public.delete_account() from public, anon;
grant execute on function public.delete_account() to authenticated;

-- 2) Only you can mark a restaurant verified. Without this, anyone signed in can
--    set verified_restaurant on their own profile and start posting food.
create or replace function public.protect_verified_flag()
returns trigger
language plpgsql
as $$
begin
  if auth.role() in ('authenticated', 'anon') then
    if tg_op = 'INSERT' then
      new.verified_restaurant := false;
    else
      new.verified_restaurant := old.verified_restaurant;
    end if;
  end if;
  return new;
end $$;

drop trigger if exists trg_protect_verified on public.profiles;
create trigger trg_protect_verified
  before insert or update on public.profiles
  for each row execute function public.protect_verified_flag();
