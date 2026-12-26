# Certificate Management

The internal root CA lives on the NPM host. Its private key should never leave that machine or be committed.

| Name | Used by |
|------|---------|
| `npm.pizza`, `*.pizza` | NPM, for clients |
| `saml.lab` | NPM, for clients; Authentik on port 9443, for the guard |

Every name must appear in the certificate's SANs.

## Certificate for Authentik

The guard verifies Authentik's certificate, so the self-signed default will not work.

1. Issue a certificate for `saml.lab` from the internal CA.
2. In the Authentik admin interface, import the certificate and its key on the certificates page.
3. Edit the default brand and select it as the web certificate.
4. Check the result from the NPM host:

```bash
openssl s_client -connect 192.168.2.69:9443 -servername saml.lab \
  -CAfile rootCA.crt.pem -verify_hostname saml.lab </dev/null | grep 'Verify return code'
# Expect: Verify return code: 0 (ok)
```

## Certificate for the guard

Copy only the root certificate to `npm/guard/rootCA.crt.pem`. Git ignores `.pem` files.
