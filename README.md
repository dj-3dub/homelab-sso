# Homelab SSO — Authentik + Nginx Proxy Manager + Internal CA

[![Status](https://img.shields.io/badge/status-active-success)]()
[![Made with ❤️ in Chicago](https://img.shields.io/badge/Made%20with%20%E2%9D%A4-Chicago-blue)]()
[![Authentik](https://img.shields.io/badge/IdP-Authentik-6C5CE7)]()
[![NPM](https://img.shields.io/badge/Reverse%20Proxy-Nginx%20Proxy%20Manager-0A84FF)]()

> LAN-only Single Sign-On for homelab services using **Authentik**, **Nginx Proxy Manager**, **ForwardAuth**, **Pi-hole**, and a custom **internal CA** for TLS trust inside a private `.lab` and `.pizza` network.

![Architecture](architecture/sso-overview.png)

---

## 🚀 Elevator Pitch

This project transforms a typical homelab into a cohesive, secure identity platform — mirroring enterprise-grade SSO patterns inside a local environment.

- **Authentik** (`https://saml.lab` @ 192.168.2.69) — Central IdP  
- **Nginx Proxy Manager (NPM)** (`https://npm.pizza` @ 192.168.2.51) — Entry point  
- **ForwardAuth Guard** — Protects NPM admin via Authentik login  
- **Internal CA** — Certificates for `*.pizza`, `npm.pizza` and `saml.lab`  
- **Pi-hole** — DNS for `.pizza` and `.lab` domains  
- **Prometheus** — Metrics, viewed from a separate Grafana VM (192.168.2.60)  

Everything runs **on-prem**, **SSL-secured**, and **documented for reproducibility**.

---

## 🎯 Why I Built This

I wanted to recreate the same identity and trust challenges found in enterprise infrastructure — but within a self-contained homelab.  
This project taught me how **SSO, DNS, and certificates intersect** in real-world production environments.

Goals:

- ✅ Build a secure federated SSO environment  
- ✅ Automate internal certificate management  
- ✅ Strengthen my understanding of PKI and DNS resolution  
- ✅ Showcase advanced homelab engineering for portfolio and recruiters  

---

## 🧩 Components

| Layer | What | Why |
|-------|------|-----|
| **IdP** | Authentik (`saml.lab`) | Central authentication (SAML/OIDC) |
| **Reverse Proxy** | NPM (`npm.pizza`) | Unified web entry point |
| **Guard** | ForwardAuth | Enforces SSO before access |
| **DNS** | Pi-hole | Local resolver for `.pizza` and `.lab` |
| **PKI** | Internal Root CA | Issues leaf certs with SANs |
| **Monitoring** | Prometheus, node-exporter, cAdvisor | Metrics for the external Grafana |

---

## ⚙️ Architecture Overview

```plaintext
[ Client ]
   │
   ▼
[ Nginx Proxy Manager .51 ]
   │
   ├──> saml.lab  → [ Authentik .69:9000 ] → Postgres
   │
   └──> npm.pizza → [ Guard :3000 ] → NPM admin :81 (after login)
                         │
                         └──> login check → [ Authentik .69:9443 ]

[ Grafana .60 ] → [ Prometheus .69:9090 ]
```

---

## 🛠️ Quick Start (for reviewers)

No secrets are committed. Adapt the IPs and hostnames to your environment.

### 1️⃣ Authentik stack (192.168.2.69)
```bash
make bootstrap                  # checks tools, creates .env
./scripts/generate-secrets.sh   # prints values for .env
nano .env                       # set AUTHENTIK_HOST, PROMETHEUS_LAN_IP and secrets
make validate
make up
make health
```
Runs Authentik 2026.11 (server + worker), Postgres, Prometheus, node-exporter and cAdvisor. Redis is no longer needed since Authentik 2025.10.

This is a **fresh install**. An existing older Authentik must be upgraded one major release at a time instead.

### 2️⃣ DNS (Pi-hole)
Both names point at NPM:
```
npm.pizza → 192.168.2.51
saml.lab  → 192.168.2.51
```

### 3️⃣ NPM proxy hosts (192.168.2.51)
| Domain | Forward to | Options |
|--------|------------|---------|
| `saml.lab` | `http://192.168.2.69:9000` | Websockets, SSL |
| `npm.pizza` | `http://192.168.2.51:3000` | Websockets, SSL |

Create `saml.lab` first, then finish the Authentik setup at `https://saml.lab/if/flow/initial-setup/`.

### 4️⃣ Protect NPM admin with the guard
1. In Authentik, create an application with a **Proxy Provider** in *Forward auth (single application)* mode, external host `https://npm.pizza`, and assign it to the embedded outpost.
2. Set up Authentik's certificate as described in [Certificate Management](docs/certificate-management.md).
3. On the NPM host, copy your root CA to `npm/guard/rootCA.crt.pem`, then run:
```bash
cd npm/guard && docker compose up -d
```

> Port 81 on the NPM host still bypasses the guard. Once SSO works, block it from the LAN with a firewall, keeping a way back in.

### 5️⃣ Grafana (192.168.2.60)
Add a Prometheus data source with the URL `http://192.168.2.69:9090`. Prometheus has no login, so allow only the Grafana VM to reach that port.

### 6️⃣ Smoke Tests
```bash
# From any client (with CA installed)
curl -I https://npm.pizza
# Expect: 302 Location: https://npm.pizza/outpost.goauthentik.io/start?rd=...
```

---

## 🔐 TLS, SANs, and Internal CA

Root CA lives on the NPM host and signs a leaf for `*.pizza`, `npm.pizza` and `saml.lab`. See [Certificate Management](docs/certificate-management.md).

### Client Trust Setup

**Ubuntu**
```bash
sudo cp rootCA.crt.pem /usr/local/share/ca-certificates/
sudo update-ca-certificates
```

**Windows**
- Import `rootCA.crt.pem` into *Trusted Root Certification Authorities*.

### Live Verification
```bash
openssl s_client -connect npm.pizza:443 -servername npm.pizza </dev/null | openssl x509 -noout -subject -ext subjectAltName
```

---

## 🔒 ForwardAuth Concept (Nginx + Authentik)

- NPM forwards `npm.pizza` to the guard on port 3000.  
- The guard checks each request with `auth_request` against Authentik, over verified TLS.  
- If unauthenticated → 401 → redirect to `/outpost.goauthentik.io/start` **on `npm.pizza`**, which hands over to `saml.lab` for login.  
- After login, the session cookie is set on `npm.pizza` and the guard allows access.

The outpost path has to be served on the protected domain: a cookie for `saml.lab` is never sent to `npm.pizza`.

See `npm/guard/nginx.conf`.

---

## 🧪 Troubleshooting

| Symptom | Fix |
|----------|-----|
| **"self-signed in certificate chain"** | Install internal CA on the client |
| **"no alternative certificate subject name matches 'npm.pizza'"** | Reissue cert with SANs `*.pizza`, `npm.pizza` |
| **"Port already in use"** | `sudo ss -tulpn | grep :3000` — stop conflicting process |
| **"Failed to connect to saml.lab"** | Ensure clients use Pi-hole, and that `saml.lab` points at NPM |
| **Guard returns 500** | Check `docker logs npm-guard`. Usually Authentik is unreachable or its certificate is not trusted |

---

## 🗺️ Roadmap

- [ ] Authentik group-based access for NPM Admin  
- [ ] mTLS between Guard ↔ Authentik  
- [ ] GitHub Action: auto-render `.dot` → `.png`  
- [ ] Backup and restore scripts  
- [ ] Add screenshots (`login`, `NPM UI`, `auth flow`)  
- [ ] Extend SSO to Grafana, Nextcloud, Portainer, Heimdall  

---

## 🧠 Lessons Learned

This project became a crash course in **identity, trust, and visibility**.

**Key takeaways:**
- 🔄 DNS configuration consistency is everything.  
- 🔐 TLS trust fails silently if SANs don’t match reality.  
- 🧩 SSO success depends on multiple systems agreeing on session state.  
- 🛠️ Debugging is easier when you can *see* cert chains and network flows.  
- 🚀 Automation matters — but so does documentation.

> 💬 “Good infrastructure is invisible — until you try to remove it.”

---

## 🙌 Credits

Built with ❤️ by **Tim Heverin**.

Thanks to the open-source community — especially the **Authentik**, **Nginx Proxy Manager**, and **Pi-hole** teams — for their incredible work and documentation that made this integration possible.  

Special thanks to the **PowerShell**, **Go**, and **DevOps** communities for shared patterns and inspiration.  

This project reflects not just the tooling, but the mindset —  
**automate everything, document everything, and learn from everything.**

---

⭐ **If you found this project helpful or inspiring, give it a star on [GitHub](https://github.com/dj-3dub/homelab-sso)!**
