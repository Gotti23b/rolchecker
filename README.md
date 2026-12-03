# QBIT Role Checker

Frontend for `rolchecker.qbit.uno`, backed by the existing QBIT Supabase project.

## Implemented

- Separate Role Checker membership, credential, signing-key and audit tables.
- The initial QBIT account confirmed by the project owner is bootstrapped as `OWNER`.
- `role-checker` Edge Function is deployed in QBIT Supabase.
- Public credential verification checks Ed25519 signature, issuer, expiry, database registration, current role and revocation state.
- Admin issuance is restricted to authenticated Role Checker members. Existing QBIT accounts are looked up by exact email.
- Credentials are stored as SHA-256 hashes only. The raw credential is returned only at issuance.
- Users can revoke their own credentials; OWNER can revoke any credential.
- `ensure_my_credential` creates a default USER membership for a signed-in QBIT account and issues a credential if the account has no active one. This is the endpoint QBIT can call after login.
- `auto_issue` is available for trusted server-to-server issuance using a separate secret; never call it from browser code.

## Supabase project

- Project: `QBIT`
- Ref: `jtxyzfjgspnmzlvztjqx`
- Function: `https://jtxyzfjgspnmzlvztjqx.supabase.co/functions/v1/role-checker`

Role Checker uses separate tables in the same database and does not modify `qbit-api` or QBIT device tables.

## Signing-key storage

The Ed25519 signing key pair is generated automatically inside the deployed `role-checker` Edge Function when the initial OWNER account first initializes Role Checker. The private JWK is sent directly to Supabase Vault through a restricted service-role RPC and is stored encrypted at rest. It is never returned to the browser, QBIT client, GitHub, or the user. The public JWK is stored in `rolechecker_signing_keys` for verification.

The Vault RPC functions are executable only by `service_role`. The private secret is not readable through the public API. Supabase Vault encrypts secrets at rest and exposes decrypted values only through its protected view; access to that view must remain restricted. See the [Supabase Vault documentation](https://supabase.com/docs/guides/database/vault).

No manual key generation, copying, or dashboard secret entry is required.

## Admin portal

The page uses the existing Supabase Auth project. Admin access sends a one-time sign-in link to an existing QBIT account; it does not create accounts. If the link is rejected, add `https://rolchecker.qbit.uno` to Supabase Auth's allowed redirect URLs.

Once signed in as OWNER or ADMIN, use the panel to assign a role and issue a credential to an existing QBIT account. The raw credential is shown once; copy it and give it securely to its owner. It cannot be recovered by administrators.

## Automatic issuance from QBIT

The deployed Edge Function supports `ensure_my_credential` with a valid QBIT user access token. QBIT can call it after a user signs in:

```http
POST /functions/v1/role-checker
apikey: <QBIT publishable key>
Authorization: Bearer <user access token>
Content-Type: application/json

{"action":"ensure_my_credential"}
```

The first call creates a USER membership if none exists and issues a credential. Later calls report the existing active credential without returning its secret again. QBIT should surface the returned credential to the user once and avoid logging it. The QBIT web client now calls this endpoint after an authenticated account session. Newly issued credentials appear in a one-time QBIT dialog; existing active credentials are not reissued.

## Security notes

- The function is deployed with gateway JWT verification disabled because the public `verify` operation must accept credentials without a Supabase login. All privileged actions independently validate the caller's Supabase user token and Role Checker membership.
- The database tables have RLS enabled and direct access revoked from `anon` and `authenticated`; only the Edge Function's service role accesses them.
- Do not put a service-role key, signing private key, or automation secret in this repository or browser code.
- OWNER is the only role allowed to grant OWNER or ADMIN. ADMIN can manage lower roles. A last active OWNER cannot be demoted.
- Until signing secrets are configured, the verifier must not confirm any credential.
