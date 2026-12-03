# QBIT Role Checker

Static frontend for `rolchecker.qbit.uno`.

## Current status

The repository currently contains the interface only. The verification backend is **not connected**. Submitting a credential displays an unavailable state; it does not validate, decode, store, or identify the credential. No credential is sent to a server by this page.

## GitHub Pages

1. Open the repository settings.
2. Go to **Pages**.
3. Set the source to deploy from the `main` branch and the root (`/`).
4. Save. The `CNAME` file is already set to `rolchecker.qbit.uno`.
5. In Donweb, point the subdomain `rolchecker` to the GitHub Pages target using the DNS records GitHub currently documents for custom domains.
6. After DNS propagates, verify the custom domain in GitHub Pages and enable HTTPS when it becomes available.

## Planned verification architecture

The production verifier must not trust a credential merely because it is well-formed. It should validate a cryptographic signature against trusted public keys, check issuer and role policy, and enforce expiration/revocation and replay protections where applicable. Private signing keys must never be placed in this static site or committed to this repository.

Until a backend and its trust/key-management model are implemented and tested, this project must continue to report verification as unavailable.
