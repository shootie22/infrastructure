#!/usr/bin/env bash
# Makes the secrets for the GlobalNews panel, redactie.yeetus.net
# (kubernetes/services/redactie/panel.yaml): its database password, and the
# secret of the Keycloak client "redactie" in both places that need it:
#   kubernetes/services/redactie/panel-secrets.sops.yaml      redactie-panel-db, redactie-panel-oidc
#   kubernetes/services/keycloak/redactie-client.sops.yaml    REDACTIE_OIDC_SECRET for config-cli
# Everything is random and made here; sops only encrypts, so no key is needed.
# Refuses to overwrite either. Run with: nix shell nixpkgs#sops -c bash scripts/create-redactie-panel-secrets.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
command -v sops >/dev/null || { echo 'sops is required: nix shell nixpkgs#sops -c bash' "$0" >&2; exit 1; }

app=kubernetes/services/redactie/panel-secrets.sops.yaml
kc=kubernetes/services/keycloak/redactie-client.sops.yaml
for f in "$app" "$kc"; do
  [[ -e "$f" ]] && { echo "Refusing to overwrite $f" >&2; exit 1; }
done

umask 077
random() { head -c 32 /dev/urandom | base64 | tr '+/' '-_' | tr -d '=\n'; }
password=$(random) client=$(random)

cat <<YAML | sops --encrypt --filename-override "$app" /dev/stdin > "$app"
apiVersion: isindir.github.com/v1alpha3
kind: SopsSecret
metadata:
  name: redactie-panel-secrets
  namespace: redactie
  annotations:
    # Before the database, which gives up on a login without a password.
    argocd.argoproj.io/sync-wave: "-1"
spec:
  secretTemplates:
    - name: redactie-panel-db
      type: kubernetes.io/basic-auth
      stringData:
        username: globalnews_panel
        password: "$password"
    - name: redactie-panel-oidc
      stringData:
        secret: "$client"
YAML

cat <<YAML | sops --encrypt --filename-override "$kc" /dev/stdin > "$kc"
apiVersion: isindir.github.com/v1alpha3
kind: SopsSecret
metadata:
  name: keycloak-config-cli-redactie
  namespace: keycloak
spec:
  secretTemplates:
    - name: keycloak-config-cli-redactie
      stringData:
        REDACTIE_OIDC_SECRET: "$client"
YAML
unset password client
echo "Encrypted: $app, $kc"
