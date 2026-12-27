#!/usr/bin/env bash
# Makes kubernetes/services/redactie/worker-secrets.sops.yaml: the worker's
# database password (redactie-worker-db) and the token the forwarder on the
# edge asks for (redactie-egress). Both are random and made here, so nothing
# has to be copied and no key is needed: sops only encrypts.
# Run with: nix shell nixpkgs#sops -c bash scripts/create-redactie-worker-secrets.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
command -v sops >/dev/null || { echo 'sops is required: nix shell nixpkgs#sops -c bash' "$0" >&2; exit 1; }
target=kubernetes/services/redactie/worker-secrets.sops.yaml
[[ -e "$target" ]] && { echo "Refusing to overwrite $target" >&2; exit 1; }

umask 077
random() { head -c 32 /dev/urandom | base64 | tr '+/' '-_' | tr -d '=\n'; }
password=$(random) token=$(random)
cat <<YAML | sops --encrypt --filename-override "$target" /dev/stdin > "$target"
apiVersion: isindir.github.com/v1alpha3
kind: SopsSecret
metadata:
  name: redactie-worker-secrets
  namespace: redactie
  annotations:
    # Before the database, which gives up on a login without a password.
    argocd.argoproj.io/sync-wave: "-1"
spec:
  secretTemplates:
    - name: redactie-worker-db
      type: kubernetes.io/basic-auth
      stringData:
        username: globalnews_worker
        password: "$password"
    - name: redactie-egress
      stringData:
        token: "$token"
YAML
unset password token
echo "Encrypted: $target"
