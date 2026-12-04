variable "domain" {
  description = "Apex domain — registered at Cloudflare Registrar, DNS hosted on Cloudflare."
  type        = string
  default     = "michaelborn.me"
}

variable "netlify_site_name" {
  description = "Netlify site name — the part before .netlify.app. Find it in the site's dashboard URL or `netlify sites:list`."
  type        = string
}

variable "netlify_team_slug" {
  description = "Netlify team slug — from app.netlify.com/teams/<slug>/."
  type        = string
}

variable "netlify_api_token" {
  description = "Netlify personal access token — app.netlify.com/user/applications."
  type        = string
  sensitive   = true
}

variable "cloudflare_api_token" {
  description = "Cloudflare API token with Zone:Zone:Edit and Zone:DNS:Edit permissions, scoped to all zones."
  type        = string
  sensitive   = true
}

variable "cloudflare_account_id" {
  description = "Cloudflare account ID — shown on the dashboard home page and every zone's Overview page."
  type        = string
}

variable "uptimerobot_api_key" {
  description = "UptimeRobot main API key — dashboard, My Settings, API section."
  type        = string
  sensitive   = true
}

locals {
  www_hostname = "www.${var.domain}"
}
