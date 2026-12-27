# globalnews

https://globalnews.ro and https://globalnews24.ro (and their `www.`): a grey
"În curând" page until the real site exists.

**These sites must never be tied to the origin's address.** So:

- Every A/CNAME record in both zones is proxied by Cloudflare
  (globalnews.ro's are in `tofu/dns-records.tf`). Never add a DNS-only one.
- globalnews.ro is left out of the deSEC standby and its multi-signer DNSSEC
  (`cloudflare_only_zones` in `tofu/dns-zones.tf`). The standby turns apex
  CNAMEs into A records with RO's address, and deSEC answers anyone who asks.
- `middleware.yaml` lets only Cloudflare's address ranges through. Anything
  that comes straight to the origin with a globalnews Host gets a 403.
- Nothing on the pages names radunenu.com or yeetus.net: `ro.radunenu.com` is
  public and has the origin's address. So Rybbit's script comes from the
  site's own `/api/`, which Caddy passes on inside the cluster (`site.yaml`).
  Don't paste in Rybbit's own snippet, which loads it from analytics.radunenu.com.
- No mail from globalnews.ro: null MX, `v=spf1 -all`, DMARC `p=reject`.

One gap stays open: a direct TLS connection to the origin with a globalnews
SNI still gets the certificate before Traefik answers 403. To close it,
filter on SNI + source address in the HAProxy front doors (dotfiles
`modules/nixos/front-door.nix`, and the edge's HAProxy).

## globalnews24.ro

Its zone is in someone else's Cloudflare account, so tofu doesn't manage it.
Set by hand there:

- `@` and `www`: CNAME to `ro.radunenu.com`, **Proxied**. Not
  `beacon.radunenu.com`: Cloudflare refuses a CNAME to a proxied name in
  another account (error 1014).
- SSL/TLS: Full (strict). Always Use HTTPS: off, for Let's Encrypt's HTTP-01.

Nothing checks that those records stay proxied, and whoever has access to that
account can look up the origin's address.

## Files

- `site.yaml`: Caddy's config and the page. Run `scripts/check-config-hash --fix` after changing it.
- `deployment.yaml`: Caddy, one copy per site.
- `ingress.yaml`: the four names, with a Let's Encrypt certificate per domain.
- `middleware.yaml`: the Cloudflare-only allowlist.
- `networkpolicy.yaml`: the pods reach only DNS and Rybbit's backend.

## Check

    curl -sI https://globalnews.ro                                   # 200, server: cloudflare
    curl -skI --resolve globalnews.ro:443:<RO's address> https://globalnews.ro   # 403
    dig globalnews.ro A @ns1.desec.io                                # no answer
