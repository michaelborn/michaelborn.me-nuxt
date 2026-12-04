output "cloudflare_nameservers" {
  description = "Nameservers assigned to the zone. Registration is on Cloudflare Registrar, so these are set automatically — reference only."
  value       = cloudflare_zone.main.name_servers
}

output "cloudflare_zone_id" {
  value = cloudflare_zone.main.id
}

output "cloudflare_zone_status" {
  description = "Zone status — active; delegation and registration both live on Cloudflare."
  value       = cloudflare_zone.main.status
}

output "netlify_site_id" {
  value = data.netlify_site.main.id
}
