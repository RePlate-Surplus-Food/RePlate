-- Keeps listings.available_quantity in step with orders.
-- Run once in the Supabase dashboard (SQL Editor). Safe to run again.
--
-- Customers can't update listings (row-level security), so the app can't do this itself.
-- NOT YET TESTED against a live database.

create or replace function public.reserve_stock()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.listings
     set available_quantity = available_quantity - new.quantity,
         status = case when available_quantity - new.quantity = 0
                       then 'sold_out' else status end
   where id = new.listing_id
     and status = 'active'
     and available_quantity >= new.quantity;

  if not found then
    raise exception 'Sorry, there is not enough of this item left.';
  end if;
  return new;
end $$;

drop trigger if exists trg_reserve_stock on public.orders;
create trigger trg_reserve_stock
  before insert on public.orders
  for each row execute function public.reserve_stock();

-- A cancelled order (including an abandoned payment) puts the food back.
create or replace function public.release_stock()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.listings
     set available_quantity = available_quantity + old.quantity,
         status = case when status = 'sold_out' then 'active' else status end
   where id = old.listing_id;
  return new;
end $$;

drop trigger if exists trg_release_stock on public.orders;
create trigger trg_release_stock
  after update of status on public.orders
  for each row
  when (new.status = 'cancelled' and old.status is distinct from 'cancelled')
  execute function public.release_stock();
