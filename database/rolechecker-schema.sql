-- Role Checker foundation for the existing QBIT Supabase project.
-- These tables are intentionally isolated from QBIT device tables.
create table if not exists public.rolechecker_memberships (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('OWNER','ADMIN','DEVELOPER','CONTRIBUTOR','USER')),
  status text not null default 'active' check (status in ('active','suspended')),
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);
create table if not exists public.rolechecker_signing_keys (
  kid text primary key,
  algorithm text not null default 'EdDSA' check (algorithm = 'EdDSA'),
  public_jwk jsonb not null,
  status text not null default 'active' check (status in ('active','retired')),
  created_at timestamptz not null default now(),
  retired_at timestamptz
);
create table if not exists public.rolechecker_credentials (
  id uuid primary key default gen_random_uuid(),
  token_hash text not null unique,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('OWNER','ADMIN','DEVELOPER','CONTRIBUTOR','USER')),
  kid text not null references public.rolechecker_signing_keys(kid),
  status text not null default 'active' check (status in ('active','revoked','expired')),
  issued_by uuid references auth.users(id) on delete set null,
  issued_at timestamptz not null default now(),
  expires_at timestamptz,
  revoked_at timestamptz,
  revoked_by uuid references auth.users(id) on delete set null,
  last_verified_at timestamptz,
  constraint rolechecker_credentials_revocation_check
    check ((status = 'revoked' and revoked_at is not null) or status <> 'revoked')
);
create index if not exists rolechecker_credentials_user_idx on public.rolechecker_credentials(user_id, issued_at desc);
create index if not exists rolechecker_credentials_status_idx on public.rolechecker_credentials(status, expires_at);
create unique index if not exists rolechecker_one_active_credential_per_user on public.rolechecker_credentials(user_id) where status = 'active';
create table if not exists public.rolechecker_audit_log (
  id bigint generated always as identity primary key,
  actor_user_id uuid references auth.users(id) on delete set null,
  target_user_id uuid references auth.users(id) on delete set null,
  action text not null,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
alter table public.rolechecker_memberships enable row level security;
alter table public.rolechecker_signing_keys enable row level security;
alter table public.rolechecker_credentials enable row level security;
alter table public.rolechecker_audit_log enable row level security;
revoke all on public.rolechecker_memberships from anon, authenticated;
revoke all on public.rolechecker_signing_keys from anon, authenticated;
revoke all on public.rolechecker_credentials from anon, authenticated;
revoke all on public.rolechecker_audit_log from anon, authenticated;
grant all on public.rolechecker_memberships to service_role;
grant all on public.rolechecker_signing_keys to service_role;
grant all on public.rolechecker_credentials to service_role;
grant all on public.rolechecker_audit_log to service_role;
revoke all on sequence public.rolechecker_audit_log_id_seq from anon, authenticated;
grant usage, select on sequence public.rolechecker_audit_log_id_seq to service_role;
-- Initial OWNER bootstrap (the user UUID resolved from the confirmed QBIT Auth email).
insert into public.rolechecker_memberships (user_id, role, status, created_by)
values ('567317a1-1381-4234-8a33-05beb1085e17', 'OWNER', 'active', null)
on conflict (user_id) do update set role='OWNER', status='active', updated_at=now();
insert into public.rolechecker_audit_log (actor_user_id, target_user_id, action, details)
values (null, '567317a1-1381-4234-8a33-05beb1085e17', 'owner_bootstrap',
        jsonb_build_object('source','initial_rolechecker_setup','role','OWNER'));
