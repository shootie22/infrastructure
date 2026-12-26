resource "cloudflare_dns_record" "this" {
  for_each = { for k, v in local.dns_records : k => v if !contains(local.failover_cloudflare_keys, k) }

  zone_id  = local.cloudflare_zone_ids[each.value.zone]
  name     = each.value.name == "@" ? each.value.zone : "${each.value.name}.${each.value.zone}"
  type     = each.value.type
  content  = lookup(each.value, "content", null)
  data     = lookup(each.value, "data", null)
  priority = lookup(each.value, "priority", null)
  proxied  = lookup(each.value, "proxied", false)
  ttl      = lookup(each.value, "ttl", 1)

  # A DNS-only address in these zones would publish the origin (dns-zones.tf).
  lifecycle {
    precondition {
      condition     = !(contains(local.cloudflare_only_zones, each.value.zone) && contains(["A", "AAAA", "CNAME"], each.value.type) && !lookup(each.value, "proxied", false))
      error_message = "${each.key}: every A/AAAA/CNAME in ${each.value.zone} must be proxied; it must never point at the origin's address."
    }
  }
}
