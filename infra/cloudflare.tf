# michaelborn.me is registered at Cloudflare Registrar (transferred in from
# Namecheap), so the zone's nameservers are assigned automatically. There is
# no registrar block: the provider removed cloudflare_registrar_domain in
# v5.28.0 (legacy Registrar API end-of-life) and the new Registrar API has no
# resource yet — registration settings live in the dashboard. See README,
# "Why the registration isn't in Terraform".
resource "cloudflare_zone" "main" {
  account = {
    id = var.cloudflare_account_id
  }
  name = var.domain
  type = "full"

  lifecycle {
    prevent_destroy = true
  }
}

# Adopted from the already-live zone (import, don't create — see README).
# The apex targets Netlify's shared apex load balancer rather than
# <site>.netlify.app: both are valid entry points routing by Host header/SNI,
# and matching the live value means apply rewrites nothing. Proxied (orange)
# also matches the live zone: Cloudflare's Universal SSL terminates TLS at
# the edge, then connects to Netlify as origin.
resource "cloudflare_dns_record" "apex" {
  zone_id = cloudflare_zone.main.id
  name    = var.domain
  content = "apex-loadbalancer.netlify.com"
  type    = "CNAME"
  ttl     = 1
  proxied = true
}

# www chains through the apex record — matches the live zone and keeps a
# single source of truth for the Netlify target.
resource "cloudflare_dns_record" "www" {
  zone_id = cloudflare_zone.main.id
  name    = local.www_hostname
  content = var.domain
  type    = "CNAME"
  ttl     = 1
  proxied = true
}

# --- Mail: Zoho inbound (MX + SPF + domain verification) ---

resource "cloudflare_dns_record" "zoho_mx_1" {
  zone_id  = cloudflare_zone.main.id
  name     = var.domain
  type     = "MX"
  priority = 10
  content  = "mx.zoho.com"
  ttl      = 1
}

resource "cloudflare_dns_record" "zoho_mx_2" {
  zone_id  = cloudflare_zone.main.id
  name     = var.domain
  type     = "MX"
  priority = 20
  content  = "mx2.zoho.com"
  ttl      = 1
}

resource "cloudflare_dns_record" "zoho_mx_3" {
  zone_id  = cloudflare_zone.main.id
  name     = var.domain
  type     = "MX"
  priority = 50
  content  = "mx3.zoho.com"
  ttl      = 1
}

resource "cloudflare_dns_record" "spf_txt" {
  zone_id = cloudflare_zone.main.id
  name    = var.domain
  type    = "TXT"
  content = "v=spf1 include:zoho.com ~all"
  ttl     = 1
}

resource "cloudflare_dns_record" "zoho_verification_txt" {
  zone_id = cloudflare_zone.main.id
  name    = var.domain
  type    = "TXT"
  content = "zoho-verification=zb15266158.zmverify.zoho.com"
  ttl     = 1
}

# --- Mail: SMTP2GO outbound (return path, link tracking, DKIM) ---

resource "cloudflare_dns_record" "smtp2go_return_cname" {
  zone_id = cloudflare_zone.main.id
  name    = "em846626.${var.domain}"
  type    = "CNAME"
  content = "return.smtp2go.net"
  ttl     = 1
}

resource "cloudflare_dns_record" "smtp2go_link_cname" {
  zone_id = cloudflare_zone.main.id
  name    = "link.${var.domain}"
  type    = "CNAME"
  content = "track.smtp2go.net"
  ttl     = 1
}

resource "cloudflare_dns_record" "smtp2go_dkim_cname" {
  zone_id = cloudflare_zone.main.id
  name    = "s846626._domainkey.${var.domain}"
  type    = "CNAME"
  content = "dkim.smtp2go.net"
  ttl     = 1
}

# DKIM public key TXT at pic._domainkey.mail — adopted as-is from the live zone.
resource "cloudflare_dns_record" "mail_dkim_txt" {
  zone_id = cloudflare_zone.main.id
  name    = "pic._domainkey.mail.${var.domain}"
  type    = "TXT"
  content = "k=rsa; p=MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQC8DIGiLSU67SWdqNb/kdhcENRSRbCj1CMvxP+2TsBkKnRpho6Rmn370j8wqetAoSjfIPAMEbtnrlITDASPmpH+fgp9LhjB1j4JCMwOVr/VrtuRuEdhLK2rvBPmVPDOAY5jGD/PFDJUJ1+toZNchVZOari/Ev36FfasRBkugFvVDQIDAQAB"
  ttl     = 1
}

# --- Google Search Console verification ---

resource "cloudflare_dns_record" "google_site_verification_txt" {
  zone_id = cloudflare_zone.main.id
  name    = var.domain
  type    = "TXT"
  content = "google-site-verification=jGG70xD95eTTTxHCyd50sophsNc2FR1Vd2WpYCayrv8"
  ttl     = 1
}
