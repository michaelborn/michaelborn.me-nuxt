# Adopted from the existing live monitor (imported, id 791962740) — every
# value matches the live monitor exactly, so apply is a no-op for this
# resource. It watches the apex URL, which 301s to www, so the redirect
# itself is covered too. Deliberately kept: existing alert-contact wiring
# and the eu monitoring region.
resource "uptimerobot_monitor" "www" {
  name     = "michaelborn.me"
  type     = "HTTP"
  url      = "https://michaelborn.me"
  interval = 300
  timeout  = 30

  check_ssl_errors        = true
  follow_redirections     = true
  ssl_expiration_reminder = false

  region_data = {
    regions = ["eu"]
  }

  response_time_threshold_mode = "off"

  # Existing notification contacts — do not drop these.
  assigned_alert_contacts = [
    {
      alert_contact_id = "2616059"
      threshold        = 0
      recurrence       = 0
    },
    {
      alert_contact_id = "5193039"
      threshold        = 0
      recurrence       = 0
    },
  ]
}

# The other monitors shown on the shared Webango status page. They are
# managed by their own repos' terraform (artbylmr.com-nuxt,
# SignatureConstruction.co) or created in the dashboard (JesseBorn), so
# they're looked up, not managed, here.
data "uptimerobot_monitor" "artbylmr" {
  id = "779385283"
}

data "uptimerobot_monitor" "signature_construction" {
  id = "779385286"
}

data "uptimerobot_monitor" "jesseborn" {
  id = "779385288"
}

# The shared Webango family status page — the account's only PSP (free
# plan allows exactly one), adopted via `terraform import
# uptimerobot_psp.webango 297934`. To put a new site on the page: create
# its monitor (in that site's repo), then add the id below + apply.
resource "uptimerobot_psp" "webango" {
  name = "Webango"

  monitor_ids = [
    uptimerobot_monitor.www.id, # michaelborn.me (this repo)
    data.uptimerobot_monitor.artbylmr.id,
    data.uptimerobot_monitor.signature_construction.id,
    data.uptimerobot_monitor.jesseborn.id,
  ]

  homepage_link = "https://michaelborn.me"
}
