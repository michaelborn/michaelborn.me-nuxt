output "cloudflare_nameservers" {
  description = "Set both of these as custom nameservers at Namecheap."
  value       = cloudflare_zone.main.name_servers
}

output "cloudflare_zone_id" {
  value = cloudflare_zone.main.id
}

output "cloudflare_zone_status" {
  description = "pending until Namecheap nameservers are switched, then active."
  value       = cloudflare_zone.main.status
}

output "netlify_site_id" {
  value = data.netlify_site.main.id
}
