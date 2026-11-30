# Cloudflare WAF custom rules. Gitea's compares, diffs, blame, archives and
# filtered issue lists cost a git process or a heavy query each, and a
# scraper on thousands of home addresses walked them for an hour on
# 2026-10-30 (docs/incidents/2026-10-30-gitea-scraper-swarm.md). Anonymous
# visitors get a challenge there: people pass it once, the swarm didn't.
# Repo pages, the API (runners included) and git over HTTPS stay open.
#
# The first version was made by hand in the dashboard that night; a zone has
# one custom-rules ruleset, so tofu takes those over (the imports below).
locals {
  # Zones with a Gitea name: the new one and the old one, still served.
  gitea_zones = toset(["yeetus.net", "radunenu.com"])
}

# The rulesets made in the dashboard, one per zone.
import {
  to = cloudflare_ruleset.waf_custom["yeetus.net"]
  id = "zones/50d92439a525c2ba9d25b5c8f673d195/0424c446704f43578263d5dacb301895"
}

import {
  to = cloudflare_ruleset.waf_custom["radunenu.com"]
  id = "zones/96f437f9336f69441170543832a79db0/c19fc14e0e76460cb99749646c50c57a"
}

resource "cloudflare_ruleset" "waf_custom" {
  for_each = local.gitea_zones

  zone_id     = local.cloudflare_zone_ids[each.key]
  name        = "default"
  description = "Managed in the infrastructure repo (tofu/waf-rules.tf)"
  kind        = "zone"
  phase       = "http_request_firewall_custom"

  rules = [{
    description = "gitea-expensive-pages"
    # /milestone/ and /archive/ added after the incident: what the swarm
    # still asked for once the first rule was in.
    expression = join(" ", [
      "(http.host eq \"git.${each.key}\"",
      "and not starts_with(http.request.uri.path, \"/api/\")",
      "and (http.request.uri.path contains \"/commit/\"",
      "or http.request.uri.path contains \"/compare/\"",
      "or http.request.uri.path contains \"/blame/\"",
      "or http.request.uri.path contains \"/archive/\"",
      "or ((http.request.uri.path contains \"/issues\"",
      "or http.request.uri.path contains \"/pulls\"",
      "or http.request.uri.path contains \"/milestone/\")",
      "and http.request.uri.query ne \"\")))",
    ])
    action = "managed_challenge"
  }]
}
