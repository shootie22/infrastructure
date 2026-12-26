locals {
  # Cloudflare zone IDs. nuke.zip is left out on purpose: it belongs to the Matrix stack.
  cloudflare_zone_ids = {
    "byradu.com"      = "1bd7a08f7a996303834428c1611f3fe4"
    "cubi.tube"       = "c61dd1dbb5cc7612e419a8db1037bd2f"
    "cubtube.lol"     = "217ce9c468a9a8b77a86a4d443942c4f"
    "globalnews.ro"   = "TODO-globalnews.ro-zone-id"
    "globalnews24.ro" = "TODO-globalnews24.ro-zone-id"
    "kronorite.com"   = "922ff0aef54f6aa92451517a0116163f"
    "radunenu.com"    = "96f437f9336f69441170543832a79db0"
    "yeetus.net"      = "50d92439a525c2ba9d25b5c8f673d195"
  }

  # Zones that must never be tied to the origin's address
  # (kubernetes/services/globalnews). They get no deSEC standby: it turns
  # apex CNAMEs into A records with RO's address, and deSEC's nameservers
  # answer anyone who asks, delegated or not. So no multi-signer DNSSEC
  # either, just Cloudflare's (dnssec.tf). Every A/CNAME in them is proxied.
  cloudflare_only_zones = toset(["globalnews.ro", "globalnews24.ro"])
}
