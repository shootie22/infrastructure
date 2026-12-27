#!/usr/bin/env bash
# Makes the secrets for GlobalNews's CI gate (kubernetes/services/redactie/cigate.yaml):
# the password of the login that may read a few columns of Gitea's job tables,
# once for Gitea's database and once for the gate, and the token the worker
# shows the gate. All random and made here; sops only encrypts.
# Run with: nix shell nixpkgs#sops -c bash scripts/create-ci-gate-secrets.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
command -v sops >/dev/null || { echo 'sops is required: nix shell nixpkgs#sops -c bash' "$0" >&2; exit 1; }
gitea=kubernetes/services/gitea/ci-gate-db.sops.yaml
gate=kubernetes/services/redactie/cigate-secrets.sops.yaml
for f in "$gitea" "$gate"; do [[ -e "$f" ]] && { echo "Refusing to overwrite $f" >&2; exit 1; }; done

umask 077
random() { head -c 32 /dev/urandom | base64 | tr '+/' '-_' | tr -d '=\n'; }
password=$(random) token=$(random)
cat <<YAML | sops --encrypt --filename-override "$gitea" /dev/stdin > "$gitea"
apiVersion: isindir.github.com/v1alpha3
kind: SopsSecret
metadata:
  name: ci-gate-db
  namespace: gitea
  annotations:
    # Before the database, which gives up on a login without a password.
    argocd.argoproj.io/sync-wave: "-1"
spec:
  secretTemplates:
    - name: gitea-pg-ci-gate
      type: kubernetes.io/basic-auth
      stringData:
        username: ci_gate
        password: "$password"
YAML
cat <<YAML | sops --encrypt --filename-override "$gate" /dev/stdin > "$gate"
apiVersion: isindir.github.com/v1alpha3
kind: SopsSecret
metadata:
  name: redactie-cigate-secrets
  namespace: redactie
spec:
  secretTemplates:
    - name: redactie-cigate-db
      stringData:
        password: "$password"
    - name: redactie-cigate
      stringData:
        token: "$token"
YAML
unset password token
echo "Encrypted: $gitea, $gate"
