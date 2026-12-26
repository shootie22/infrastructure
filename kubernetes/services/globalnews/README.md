# globalnews

https://globalnews.ro and https://globalnews24.ro (and their `www.`): a grey
"În curând" page until the real site exists.

**These sites must never be tied to the origin's address.** So:

- Every A/CNAME record in both zones is proxied by Cloudflare
  (`tofu/dns-records.tf`). Never add a DNS-only one.
- The zones are left out of the deSEC standby and its multi-signer DNSSEC
  (`cloudflare_only_zones` in `tofu/dns-zones.tf`). The standby turns apex
  CNAMEs into A records with RO's address, and deSEC answers anyone who asks.
- `middleware.yaml` lets only Cloudflare's address ranges through. Anything
  that comes straight to the origin with a globalnews Host gets a 403.
- No mail: null MX, `v=spf1 -all`, DMARC `p=reject`.

One gap stays open: a direct TLS connection to the origin with a globalnews
SNI still gets the certificate before Traefik answers 403. To close it,
filter on SNI + source address in the HAProxy front doors (dotfiles
`modules/nixos/front-door.nix`, and the edge's HAProxy).

## Files

- `site.yaml`: Caddy's config and the page. Run `scripts/check-config-hash --fix` after changing it.
- `deployment.yaml`: Caddy, one copy per site.
- `ingress.yaml`: the four names, with a Let's Encrypt certificate.
- `middleware.yaml`: the Cloudflare-only allowlist.
- `networkpolicy.yaml`: no egress.

## Check

    curl -sI https://globalnews.ro                                   # 200, server: cloudflare
    curl -skI --resolve globalnews.ro:443:<RO's address> https://globalnews.ro   # 403
    dig globalnews.ro A @ns1.desec.io                                # no answer
