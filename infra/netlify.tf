# The Netlify provider cannot create sites (no netlify_site resource), so the
# site itself is created in the dashboard or via `netlify sites:create` and
# only looked up here. Build config stays in ../netlify.toml.

data "netlify_site" "main" {
  name = var.netlify_site_name
}

resource "netlify_site_domain_settings" "main" {
  site_id = data.netlify_site.main.id
  # www is primary. The apex is intentionally NOT a Netlify domain alias:
  # the apex -> www 301 is owned by the full-URL redirect in ../netlify.toml
  # (Netlify's documented pattern for external DNS), and domain_aliases stays
  # empty to match the live site exactly.
  custom_domain  = local.www_hostname
  domain_aliases = []
}
