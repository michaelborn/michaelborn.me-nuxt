---
title: "Terraform for Freelance Clients"
date: '2026-12-03T09:15:00-05:00'
tags: [ 'terraform', 'freelancing', 'cloudflare', 'namecheap' ]
draft: true
---

GPT Luna and I just reworked my personal site to automate *nearly* all of its setup in terraform, and thought I'd blog a bit about how it works.

- [Define services and variables](#define-services-and-variables)
- [Domain Registration](#domain-registration)
- [DNS Records](#dns-records)
- [Netlify Hosting](#netlify-hosting)
- [Uptime Robot](#uptime-robot)
- [Validate On Push](#validate-on-push)

## Define services and variables

For a simple site like [michaelborn.me](https://michaelborn.me), there are just a few services I needed:

* Cloudflare (domain registration and DNS management)
* Netlify (static site hosting)
* Uptime Robot (uptime monitors)


Later, I'd like to add [sentry.io](https://sentry.io)... but we'll leave that for another day. :) 

For each of these I needed to grab an API key or token from my account settings, as well as a few other details. Note that neither Cloudflare domain registration nor Netlify site setup are programmable at this time, so you'll need to set those up through the UI before continuing.

Once I had the api keys/tokens and a few other details, I recorded them in a vcs-ignored `.tfvars` file:

```sh
# terraform.tfvars
domain = "michaelborn.me"

netlify_site_name = "mysitename"
netlify_team_slug = "myteamslug"

cloudflare_account_id = "xyz_123"

netlify_api_token    = "netlify_api_token_here"
cloudflare_api_token = "cloudflare_api_token_here"
uptimerobot_api_key  = "uptime_robot_api_key"
```

For anyone following along, it it is HIGHLY important you ignore this file from your VCS of choice!

```sh
echo 'terraform.tfvars' >> .gitignore
```

## Domain Registration

Next I needed to set up the cloudflare zone for my domain:

```hcl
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
```

Remember that `var.domain` and `var.cloudflare_account_id` are both defined in `terraform.tfvars`.

I purposely set `lifecycle.prevent_destroy = true` to prevent terraform from ever destroying (or creating a plan to destroy) this zone. Doing so would be a bit catastrophic for my site, obviously. For my purposes, I consider domain names write-once. :) 

> I actually transferred my domain from Namecheap to Cloudflare during this process for _reasons that I'll blog about later_. When I completed the migration, I discovered that Cloudflare's terraform provider no longer supports domain creation! Not that it matters for existing sites, but it's worth knowing that for new projects you'll be required to use the UI to purchase the domain and do the initial setup. See [this feature request](https://github.com/cloudflare/terraform-provider-cloudflare/issues/7470) for more info.

## DNS Records

Next, I needed to define 

```hcl
resource "cloudflare_dns_record" "apex" {
  zone_id = cloudflare_zone.main.id
  name    = var.domain
  content = "apex-loadbalancer.netlify.com"
  type    = "CNAME"
  ttl     = 1     # 1 = "auto"; Cloudflare manages it
  proxied = true  # orange cloud: TLS terminates at Cloudflare's edge
}
```



## Netlify Hosting



```hcl
data "netlify_site" "main" {
  name = var.netlify_site_name
}

resource "netlify_site_domain_settings" "main" {
  site_id        = data.netlify_site.main.id
  custom_domain  = "www.${var.domain}"
  domain_aliases = []
}
```

Here `www` is the primary domain, and the apex → www 301 redirect is owned by `netlify.toml` — Netlify's documented pattern when DNS lives outside Netlify:

```toml
[[redirects]]
from = "https://michaelborn.me/*"
to = "https://www.michaelborn.me/:splat"
status = 301
```

Build settings stay in `netlify.toml` too. When the site is git-connected, the repo file wins anyway, so there's no sense duplicating it in Terraform.

## Uptime Robot

```hcl
resource "uptimerobot_monitor" "www" {
  name     = var.domain
  type     = "HTTP"
  url      = "https://${var.domain}"
  interval = 300
  timeout  = 30

  check_ssl_errors    = true
  follow_redirections = true
}
```

## Validate On Push

```yaml
name: Terraform Validate

on:
  push:
    branches: [main]
    paths:
      - "infra/**"
      - ".github/workflows/terraform-validate.yml"
  pull_request:
    branches: [main]
    paths:
      - "infra/**"
      - ".github/workflows/terraform-validate.yml"

jobs:
  validate:
    name: Validate Terraform config
    runs-on: ubuntu-latest
    steps:
      - name: Checkout
        uses: actions/checkout@v7

      - name: terraform validate
        uses: dflook/terraform-validate@v2
        with:
          path: infra
```
