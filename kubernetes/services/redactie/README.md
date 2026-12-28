# redactie: GlobalNews before launch

The preview of GlobalNews (repo globalnews/website) at
https://redactie-site.yeetus.net. The public domains stay on
[globalnews](../globalnews), the "În curând" page, until launch. The worker that
gathers news runs here too, and the editors' panel, https://redactie.yeetus.net.

- `deployment.yaml`: the site, one copy. It shows nine sample stories that are
  part of the image and has a switch between the logos and the two looks. No
  database, no secrets, no network out.
- `oauth2-proxy.yaml`, `ingress.yaml`: every request needs a login from the
  `globalnews` group in network-yeetus. The client is `redactie-site` in
  `keycloak/realms.yaml`, with its own gate.
- `panel.yaml`: where the editors work. It signs people in itself through the
  client `redactie` in `keycloak/realms.yaml` and takes nobody without a second
  factor. Editors are the `globalnews` group; `globalnews-admins` may also change
  the rules. Secrets: `panel-secrets.sops.yaml` and
  `../keycloak/redactie-client.sops.yaml`, made by
  `scripts/create-redactie-panel-secrets.sh`.
- `worker.yaml`: asks 600 or so feeds when they're due and keeps the headlines.
  Publishes nothing. On start it also updates the tables, adds new sources and
  approves those proposed up to the day written there.
- `egress.yaml`: the forwarder on the edge VPS. Every feed request goes through
  it, none from home. With it down, fetching waits.
- `cigate.yaml`: the CI gate. The AI may use a Mac mini only while this says no
  build runs or waits there. Reads a few columns of Gitea's job tables
  (`../gitea/ci-gate.yaml`).
- `measure.yaml`: two jobs, started by hand, that measure candidate models on
  the Macs.
- `database.yaml`: `redactie-db`, an instance in each site. The worker's login
  can't change what a source may be used for. Dumped hourly to fuji's
  `/var/lib/pg-dumps/redactie.dump`, without the rows of `item_texts` (other
  outlets' words, which may not outlive 72 hours).
- `updater.yaml`: fast lane. Every push to main in globalnews/website builds
  `:main`, and this restarts everything onto it within 5 minutes.
- `networkpolicy.yaml`: only Traefik and the nodes reach the site; the worker
  reaches only its database and the forwarder; the forwarder only the internet.
- `secret.sops.yaml` and `../keycloak/redactie-site-client.sops.yaml`: the login's
  secrets, made by `scripts/create-redactie-secrets.sh`.
- `registry-secret.sops.yaml`: the pull token for the private image, made by
  `scripts/create-redactie-registry-secret.sh`.

- `cigate-secrets.sops.yaml` and `../gitea/ci-gate-db.sops.yaml`: the gate's
  database password and token, made by `scripts/create-ci-gate-secrets.sh`.
- `worker-secrets.sops.yaml`: the worker's database password and the forwarder's
  token, made by `scripts/create-redactie-worker-secrets.sh`.

Stop gathering: `kubectl -n redactie scale deployment/worker --replicas=0` works
until the next sync; for longer, set `replicas: 0` in `worker.yaml`.

Restore: `pg_restore --clean --if-exists -d globalnews redactie.dump`, then
restart the worker.

Who gets in: the `globalnews` list in `../keycloak/members.sops.yaml`.
