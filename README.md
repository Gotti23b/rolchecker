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

## Required one-time signing-key setup

The function is deployed, but signing keys still need to be configured before issuing or verifying real credentials.

1. Open `key-setup.html` locally or at `https://rolchecker.qbit.uno/key-setup.html`.
2. Generate one Ed25519 key pair. The page generates it in the browser and does not transmit the private key.
3. In Supabase Dashboard → QBIT → Edge Functions → Secrets, add these exact secrets:
   - `ROLECHECKER_SIGNING_PRIVATE_JWK` = the generated private JWK JSON
   - `ROLECHECKER_SIGNING_PUBLIC_JWK` = the generated public JWK JSON
   - `ROLECHECKER_SIGNING_KID` = the generated key ID
4. Save the secrets. Supabase makes updated secrets available to Edge Functions without a redeploy.
5. Do not commit the private JWK to GitHub or paste it into chat. Keep a protected backup.

Supabase's official secret setup guide: https://supabase.com/docs/guides/functions/secrets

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
