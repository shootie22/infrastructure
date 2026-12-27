#!/usr/bin/env bash
# Makes the secrets for redactie-site.yeetus.net (kubernetes/services/redactie): a new
# random secret for the Keycloak client "redactie-site", in both places that need it,
# and oauth2-proxy's cookie secret:
#   kubernetes/services/redactie/secret.sops.yaml       redactie-oauth2 (oauth2-proxy)
#   kubernetes/services/keycloak/redactie-site-client.sops.yaml   REDACTIE_SITE_OAUTH2_SECRET for config-cli
# Refuses to overwrite either. Run with: nix shell nixpkgs#sops -c bash scripts/create-redactie-secrets.sh
set -euo pipefail
repo_root=$(git rev-parse --show-toplevel)
cd "$repo_root"
command -v sops >/dev/null || { echo 'sops is required: nix shell nixpkgs#sops -c bash' "$0" >&2; exit 1; }

app=kubernetes/services/redactie/secret.sops.yaml
kc=kubernetes/services/keycloak/redactie-site-client.sops.yaml
for f in "$app" "$kc"; do
  [[ -e "$f" ]] && { echo "Refusing to overwrite $f" >&2; exit 1; }
done

umask 077
client_secret=$(head -c 32 /dev/urandom | base64 | tr '+/' '-_' | tr -d '=\n')
# 32 random bytes, URL-safe base64, as oauth2-proxy expects for AES-256.
cookie_secret=$(head -c 32 /dev/urandom | base64 | tr '+/' '-_' | tr -d '=\n')

cat <<YAML | sops --encrypt --filename-override "$app" /dev/stdin > "$app"
apiVersion: isindir.github.com/v1alpha3
kind: SopsSecret
metadata:
  name: redactie-oauth2
  namespace: redactie
spec:
  secretTemplates:
    - name: redactie-oauth2
      stringData:
        OAUTH2_PROXY_CLIENT_SECRET: "$client_secret"
        OAUTH2_PROXY_COOKIE_SECRET: "$cookie_secret"
YAML

cat <<YAML | sops --encrypt --filename-override "$kc" /dev/stdin > "$kc"
apiVersion: isindir.github.com/v1alpha3
kind: SopsSecret
metadata:
  name: keycloak-config-cli-redactie-site
  namespace: keycloak
spec:
  secretTemplates:
    - name: keycloak-config-cli-redactie-site
      stringData:
        REDACTIE_SITE_OAUTH2_SECRET: "$client_secret"
YAML
unset client_secret cookie_secret
echo "Encrypted: $app, $kc"
