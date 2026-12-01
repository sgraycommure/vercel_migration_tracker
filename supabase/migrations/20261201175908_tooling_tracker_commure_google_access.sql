create or replace function tooling_tracker_private.workspace_role()
returns text
language sql stable security definer
set search_path = ''
as $$
  select coalesce((
    select coalesce(u.access_role::text, 'User')
    from public.ent_ops_users u
    where lower(trim(u.email)) = lower(a.email) and u.active is true
    order by case lower(coalesce(u.access_role::text, 'User')) when 'admin' then 0 when 'exec' then 1 else 2 end
    limit 1
  ), 'User')
  from auth.users a
  where a.id = auth.uid()
    and a.email_confirmed_at is not null
    and lower(a.email) = lower(auth.jwt()->>'email')
    and lower(a.email) ~ '^[^@]+@commure[.]com$'
    and exists (
      select 1
      from auth.identities i
      where i.user_id = a.id
        and i.provider = 'google'
        and lower(i.identity_data->>'email') = lower(a.email)
        and i.identity_data->>'email_verified' = 'true'
    )
$$;
