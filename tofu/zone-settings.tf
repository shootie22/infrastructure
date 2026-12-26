# Zone settings for the cloudflare_only_zones (dns-zones.tf). The other zones'
# settings were made in the dashboard.
#
# ssl strict: Cloudflare talks to the origin over HTTPS and checks its
# certificate. Always Use HTTPS stays off: Traefik already redirects, and
# Let's Encrypt's HTTP-01 challenges have to reach the origin over plain HTTP.
locals {
  cloudflare_only_zone_settings = merge([
    for z in local.cloudflare_only_zones : {
      "${z}/ssl"             = { zone = z, setting = "ssl", value = "strict" }
      "${z}/min_tls_version" = { zone = z, setting = "min_tls_version", value = "1.2" }
    }
  ]...)
}

resource "cloudflare_zone_setting" "cloudflare_only" {
  for_each = local.cloudflare_only_zone_settings

  zone_id    = local.cloudflare_zone_ids[each.value.zone]
  setting_id = each.value.setting
  value      = each.value.value
}
