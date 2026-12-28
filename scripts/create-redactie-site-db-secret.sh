#!/usr/bin/env bash
# Makes the database password of the GlobalNews site's own login
# (kubernetes/services/redactie/deployment.yaml):
#   kubernetes/services/redactie/site-db-secret.sops.yaml      redactie-site-db
# It is random and made here; sops only encrypts, so no key is needed.
# Refuses to overwrite. Run with: nix shell nixpkgs#sops -c bash scripts/create-redactie-site-db-secret.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
command -v sops >/dev/null || { echo 'sops is required: nix shell nixpkgs#sops -c bash' "$0" >&2; exit 1; }

f=kubernetes/services/redactie/site-db-secret.sops.yaml
[[ -e "$f" ]] && { echo "Refusing to overwrite $f" >&2; exit 1; }

umask 077
password=$(head -c 32 /dev/urandom | base64 | tr '+/' '-_' | tr -d '=\n')
cat <<YAML | sops --encrypt --filename-override "$f" /dev/stdin > "$f"
apiVersion: isindir.github.com/v1alpha3
kind: SopsSecret
metadata:
  name: redactie-site-db-secret
  namespace: redactie
  annotations:
    # Before the database, which gives up on a login without a password.
    argocd.argoproj.io/sync-wave: "-1"
spec:
  secretTemplates:
    - name: redactie-site-db
      type: kubernetes.io/basic-auth
      stringData:
        username: globalnews_web
        password: "$password"
YAML
unset password
echo "Encrypted: $f"
