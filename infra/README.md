# Infra plan — Namecheap + Cloudflare + Netlify (+ UptimeRobot)

Terraform wiring for michaelborn.me: registered at Namecheap, DNS on Cloudflare,
site on Netlify, uptime monitoring on UptimeRobot.

```mermaid
flowchart LR
  NC[Namecheap<br/>registrar] -- delegates NS --> CF[Cloudflare<br/>DNS zone]
  CF -- flattened CNAME<br/>apex + www --> NET[Netlify<br/>site + custom domain]
  UR[UptimeRobot<br/>monitor + status page] -- HTTPS check --> NET
```

| Layer | Where | Terraform-managed? |
| --- | --- | --- |
| Domain registration | Namecheap | **No — deliberate** (see "Why Namecheap isn't in Terraform") |
| DNS | Cloudflare | Yes — `cloudflare.tf` (zone + full record set: site, Zoho mail, SMTP2GO, verification) |
| Site + custom domains | Netlify | Yes — `netlify.tf` (site must already exist; build config stays in `../netlify.toml`) |
| Uptime monitoring | UptimeRobot | Yes — `uptimerobot.tf` (monitor + public status page) |

## Order of operations

### 1. Collect credentials

| Value | Where to get it |
| --- | --- |
| `cloudflare_api_token` | Cloudflare dashboard → My Profile → API Tokens. Create a token with **Zone / Zone / Edit** and **Zone / DNS / Edit**, zone resources set to **All zones** (a zone-scoped token cannot create a new zone) |
| `cloudflare_account_id` | Cloudflare dashboard home (also on any zone's Overview right rail) |
| `netlify_api_token` | app.netlify.com/user/applications → personal access token |
| `netlify_site_name`, `netlify_team_slug` | Netlify dashboard URL or `netlify sites:list` |
| `uptimerobot_api_key` | UptimeRobot → My Settings → API → Main API Key |

Everything above — tokens included — goes in `infra/terraform.tfvars`.
Terraform auto-loads that file and git ignores it (`infra/*.tfvars`), so the
values persist across reboots with no `TF_VAR_*` exports. Same
plaintext-on-disk trust model as a `.env` file; if you ever prefer env vars,
`export TF_VAR_<name>=...` still works alongside.

The Netlify site itself must already exist (it does — this repo deploys it).
The current provider has no `netlify_site` resource, so sites are created in
the dashboard/CLI and only *referenced* from Terraform.

### 2. Configure and first apply

```bash
cd infra
terraform init
cp terraform.tfvars.example terraform.tfvars   # fill in, tokens included — gitignored
terraform apply
```

This manages:

- `cloudflare_zone` + the full live record set: apex → Netlify's apex load
  balancer, `www` → apex (both proxied), Zoho MX/SPF/verification, SMTP2GO
  return/link/DKIM, DKIM TXT, Google site-verification TXT
- Netlify domain settings: `www` primary; the apex→www 301 stays owned by
  `../netlify.toml` (domain aliases kept empty to match the live site)
- UptimeRobot HTTP monitor (5 min interval) + public status page

The zone, DNS records, Netlify domain settings, and the existing UptimeRobot
monitor are all imported (see "Importing existing resources"), so `terraform
plan` shows no changes to any of them — the only thing the first apply
creates is the public status page.

### 3. Cut over nameservers at Namecheap — already done

The domain still *renews* at Namecheap (registration hasn't moved — see
"Later: move registration to Cloudflare"), but it already delegates DNS to
Cloudflare: the zone is **active** on `bailey`/`yichun.ns.cloudflare.com`.
Keep the rest of this step only as a rebuild-from-scratch reference:

Namecheap → Domain List → Manage → **Nameservers → Custom DNS** → paste the
two values from:

```bash
terraform output cloudflare_nameservers
```

**Before** flipping: if the domain currently resolves via Namecheap
BasicDNS/Netlify DNS or anywhere else, snapshot and recreate *every* live
record (especially MX/SPF/DKIM/DMARC if the domain handles mail) in
`cloudflare.tf` and re-apply. DNS-only website records are already covered by
the two CNAMEs above.

### 4. Verify

- Zone activation: Cloudflare emails when the zone goes **active** (usually
  minutes–hours). Or `terraform apply -refresh-only` then
  `terraform output cloudflare_zone_status`.
- Certificates: once DNS resolves, Netlify auto-provisions Let's Encrypt for
  both hostnames (Domain management → "Check DNS" if it stalls; a redeploy
  also nudges it).
- End-to-end:

  ```bash
  curl -sI https://michaelborn.me       # 301 -> https://www.michaelborn.me
  curl -sI https://www.michaelborn.me   # 200, served by Netlify
  ```

- UptimeRobot shows the monitor up within ~5 minutes.

## Gotchas

- **The site records are orange-clouded (proxied)** — adopted from the
  pre-existing live zone instead of changing it. Cloudflare's Universal SSL
  terminates TLS at the edge and connects to Netlify as origin (keep SSL/TLS
  mode at Full or Full (strict)). If Netlify-side cert trouble ever shows up,
  the escape hatch is `proxied = false` so Netlify's own Let's Encrypt takes
  over — a live DNS change, so do it deliberately.
- **Apex CNAME is fine.** Cloudflare flattens CNAMEs at the zone apex, so no
  ALIAS/ANAME type or hardcoded IPs are needed. The apex targets Netlify's
  shared `apex-loadbalancer.netlify.com` — a documented entry point that
  routes by Host header/SNI, same pool as `<site>.netlify.app` — and `www`
  chains through the apex rather than pointing at Netlify directly.
- **Cloudflare provider is v5.** DNS records are `cloudflare_dns_record`
  (v4's `cloudflare_record` no longer exists), record names must be full
  FQDNs, and `content` replaces v4's `value`.
- **`www` is the primary domain**, and the apex→www 301 is owned by the
  full-URL redirect in `../netlify.toml` — Netlify's documented pattern when
  DNS is external. That rule is load-bearing, not redundant; the apex is
  deliberately *not* a Netlify domain alias (the live site has none). To
  flip canonical to the apex: change `custom_domain` in `netlify.tf`,
  rewrite the `netlify.toml` redirect to www→apex, and adjust the Cloudflare
  records.
- **Build config stays in `netlify.toml`.** For a git-connected site the repo
  file wins anyway; don't add `netlify_site_build_settings` alongside it.
- **State is local** (`infra/terraform.tfstate`, gitignored). If lost, re-import
  (below) or re-apply — everything here is declarative. Move to a remote
  backend if this setup grows. Note `terraform destroy` deletes the zone and
  records (the `prevent_destroy` guard on the zone blocks accidental removal —
  remove that lifecycle block intentionally if you ever mean it).

## Importing existing resources

If pieces already exist (zone made in the dashboard, domain already attached
in Netlify, monitor already created):

```bash
terraform import cloudflare_zone.main <zone_id>
terraform import cloudflare_dns_record.apex <zone_id>/<record_id>
terraform import cloudflare_dns_record.www <zone_id>/<record_id>
terraform import cloudflare_dns_record.zoho_mx_1 <zone_id>/<record_id>
terraform import cloudflare_dns_record.zoho_mx_2 <zone_id>/<record_id>
terraform import cloudflare_dns_record.zoho_mx_3 <zone_id>/<record_id>
terraform import cloudflare_dns_record.spf_txt <zone_id>/<record_id>
terraform import cloudflare_dns_record.zoho_verification_txt <zone_id>/<record_id>
terraform import cloudflare_dns_record.smtp2go_return_cname <zone_id>/<record_id>
terraform import cloudflare_dns_record.smtp2go_link_cname <zone_id>/<record_id>
terraform import cloudflare_dns_record.smtp2go_dkim_cname <zone_id>/<record_id>
terraform import cloudflare_dns_record.mail_dkim_txt <zone_id>/<record_id>
terraform import cloudflare_dns_record.google_site_verification_txt <zone_id>/<record_id>
terraform import netlify_site_domain_settings.main <site_id>
terraform import uptimerobot_monitor.www <monitor_id>
```

Then `terraform plan` should show no changes.

## Why Namecheap isn't in Terraform

There is no maintained official Namecheap provider, enabling API access buys
almost nothing, and the long-term plan is Cloudflare Registrar anyway — a
registrar transfer is a dashboard + EPP-code process on both sides, not
something Terraform manages. Namecheap's only roles here (nameserver switch
now, transfer release later) take about two minutes each in the dashboard.

## Later: move registration to Cloudflare

Delegation is done; registration isn't. The domain still renews at Namecheap
today, and this setup is deliberately transfer-ready — Cloudflare Registrar
*requires* the zone to be active on Cloudflare DNS, which it already is.

1. Wait until the domain is ≥60 days past registration or the last registrant
   change (ICANN transfer lock).
2. Namecheap: Domain List → Manage → disable **Transfer Lock**, copy the
   **EPP/auth code**, disable auto-renew.
3. Cloudflare dashboard → Domain Registration → Transfer Domains → enter the
   domain + EPP code → pay one year at-cost renewal → approve the
   confirmation emails → ~5–7 days (Namecheap can expedite the release).
4. Afterward: registrar billing runs through Cloudflare; DNS is untouched and
   nothing in Terraform changes.

## Files

| File | Contents |
| --- | --- |
| `main.tf` | Terraform + provider blocks (cloudflare v5, netlify, uptimerobot) |
| `variables.tf`, `terraform.tfvars.example` | inputs; copy to gitignored `terraform.tfvars` (tokens included) |
| `cloudflare.tf` | zone + full record set: proxied site records, Zoho mail, SMTP2GO, verification TXTs |
| `netlify.tf` | site lookup + domain attachment (www primary) |
| `uptimerobot.tf` | existing monitor adopted exactly (alert contacts + eu region kept) + public status page |
| `outputs.tf` | assigned nameservers, zone id/status, site id |
