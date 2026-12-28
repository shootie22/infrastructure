#!/usr/bin/env bash
# Makes the secret with which GlobalNews's panel writes every version of a
# prompt into globalnews/llm-prompts (kubernetes/services/redactie/panel.yaml):
#   kubernetes/services/redactie/prompts-secret.sops.yaml   redactie-prompts
# Asks for the token of an account that reaches that repo and nothing else: a
# Gitea token can't be limited to one repo, only the account behind it can.
# Refuses to overwrite. Run with: nix shell nixpkgs#sops nixpkgs#curl -c bash scripts/create-redactie-prompts-secret.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
command -v sops >/dev/null || { echo 'sops is required: nix shell nixpkgs#sops nixpkgs#curl -c bash' "$0" >&2; exit 1; }

out=kubernetes/services/redactie/prompts-secret.sops.yaml
[[ -e "$out" ]] && { echo "Refusing to overwrite $out" >&2; exit 1; }

umask 077
read -rsp 'Token of the account (nothing shows): ' token; echo
[[ "$token" =~ ^[0-9a-f]{40}$ ]] || { echo "That isn't a Gitea token: 40 characters, 0-9 and a-f" >&2; exit 1; }

# What it can see has to be that one repo. The token goes in on stdin, so it
# isn't in the process list.
api() { curl -sf -H @- "https://git.yeetus.net/api/v1/$1" <<< "Authorization: token $token"; }
api repos/globalnews/llm-prompts >/dev/null || { echo "The account can't open globalnews/llm-prompts: add it there with write access" >&2; exit 1; }
if api repos/globalnews/website >/dev/null || api repos/radu/infrastructure >/dev/null; then
  echo "This account reaches other repos as well. Use one that only reaches llm-prompts." >&2; exit 1
fi

cat <<YAML | sops --encrypt --filename-override "$out" /dev/stdin > "$out"
apiVersion: isindir.github.com/v1alpha3
kind: SopsSecret
metadata:
  name: redactie-prompts
  namespace: redactie
spec:
  secretTemplates:
    - name: redactie-prompts
      stringData:
        repo: https://git.yeetus.net/globalnews/llm-prompts
        token: "$token"
YAML
unset token
echo "Encrypted: $out"
