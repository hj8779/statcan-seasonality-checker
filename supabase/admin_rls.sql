-- Public read-only; only registered admins can write.
-- Safe to run again (for example after `drizzle-kit push`).
-- The scanner connects as the table owner, so RLS does not affect it.

create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

create table if not exists private.admins (
  user_id uuid primary key references auth.users (id) on delete cascade
);
revoke all on private.admins from public, anon, authenticated;

create or replace function private.is_admin()
returns boolean language sql stable security definer set search_path = ''
as $$ select exists (select 1 from private.admins where user_id = (select auth.uid())) $$;
revoke all on function private.is_admin() from public, anon;
grant execute on function private.is_admin() to authenticated;

-- Lets the /admin page show whether the signed-in account is an admin.
create or replace function public.is_admin()
returns boolean language sql stable security invoker set search_path = ''
as $$ select private.is_admin() $$;
revoke all on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

drop policy if exists allow_all on public.scan_tasks;
drop policy if exists "Allow public select" on public.vectors;

do $$
declare t text;
begin
  foreach t in array array['vectors', 'scan_tasks', 'analysis_results'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from anon', t);
    execute format('revoke truncate, references, trigger on public.%I from authenticated', t);

    execute format('drop policy if exists public_read on public.%I', t);
    execute format('create policy public_read on public.%I for select to anon, authenticated using (true)', t);
    execute format('drop policy if exists admin_insert on public.%I', t);
    execute format('create policy admin_insert on public.%I for insert to authenticated with check ((select private.is_admin()))', t);
    execute format('drop policy if exists admin_update on public.%I', t);
    execute format('create policy admin_update on public.%I for update to authenticated using ((select private.is_admin())) with check ((select private.is_admin()))', t);
    execute format('drop policy if exists admin_delete on public.%I', t);
    execute format('create policy admin_delete on public.%I for delete to authenticated using ((select private.is_admin()))', t);
  end loop;
end $$;

revoke usage, update on sequence public.vectors_id_seq, public.scan_tasks_id_seq, public.analysis_results_id_seq from anon;

-- To make an account an admin (after creating it under Authentication > Users):
-- insert into private.admins (user_id) select id from auth.users where email = 'you@example.com';
