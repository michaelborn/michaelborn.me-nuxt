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

# The only genuinely new resource: a public status page. Delete this block
# if you don't want one.
resource "uptimerobot_psp" "status" {
  name        = "${var.domain} status"
  monitor_ids = [uptimerobot_monitor.www.id]
}
