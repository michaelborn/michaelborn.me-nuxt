terraform {
  required_version = ">= 1.8"

  # Exact pins (not ~> ranges): provider upgrades must be a deliberate,
  # reviewed change — bump the pin here and re-run `terraform init` to
  # refresh .terraform.lock.hcl (committed). Never `terraform init
  # -upgrade`. Context: HCSEC-2026-64 (Dec 2026) HashiCorp CI compromise.
  # Our providers are third-party and were out of scope of that incident;
  # the discipline applies regardless.
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "5.29.0"
    }
    netlify = {
      source  = "netlify/netlify"
      version = "0.4.4"
    }
    uptimerobot = {
      source  = "uptimerobot/uptimerobot"
      version = "1.15.0"
    }
  }
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}

provider "netlify" {
  token             = var.netlify_api_token
  default_team_slug = var.netlify_team_slug
}

provider "uptimerobot" {
  api_key = var.uptimerobot_api_key
}
