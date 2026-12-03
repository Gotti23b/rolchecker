create unique index if not exists rolechecker_one_active_credential_per_user
on public.rolechecker_credentials(user_id)
where status = 'active';
