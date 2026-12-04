terraf "orm" {
  required_version = ">= 1.8"

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }
    netlify = {
      source  = "netlify/netlify"
      version = "~> 0.4.0"
    }
    uptimerobot = {
      source  = "uptimerobot/uptimerobot"
      version = "~> 1.15"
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
