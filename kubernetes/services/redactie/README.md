# redactie: GlobalNews before launch

The preview of GlobalNews (repo globalnews/website) at
https://redactie-site.yeetus.net. The public domains stay on
[globalnews](../globalnews), the "În curând" page, until launch. The editors'
panel (redactie.yeetus.net) and the worker that gathers news come to this
namespace later.

- `deployment.yaml`: the site, one copy. It shows nine sample stories that are
  part of the image and has a switch between the logos and the two looks. No
  database, no secrets, no network out.
- `oauth2-proxy.yaml`, `ingress.yaml`: every request needs a login from the
  `globalnews` group in network-yeetus. The client is `redactie-site` in
  `keycloak/realms.yaml`, with its own gate.
- `updater.yaml`: fast lane. Every push to main in globalnews/website builds
  `:main`, and this restarts the site onto it within 5 minutes.
- `networkpolicy.yaml`: only Traefik and the nodes reach the site.
- `secret.sops.yaml` and `../keycloak/redactie-site-client.sops.yaml`: the login's
  secrets, made by `scripts/create-redactie-secrets.sh`.
- `registry-secret.sops.yaml`: the pull token for the private image, made by
  `scripts/create-redactie-registry-secret.sh`.

Who gets in: the `globalnews` list in `../keycloak/members.sops.yaml`.
