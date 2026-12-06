# Loom

loom.yeetus.net: projects, ideas and plans next to Gitea, end-to-end encrypted. The code and its docs are in [radu/loom](https://git.yeetus.net/radu/loom).

- **loom** (deployment.yaml): the server, one copy per site. It stores ciphertext only and never holds content keys.
- **loom-agent** (agent.yaml): the assistant and Gitea sync. Exactly one. It's a member of the projects where AI is switched on, and decrypts only in memory.
- **loom-db** (database.yaml): CNPG, one instance per site, with an hourly dump to fuji for Borg.
- **Sign-in:** Keycloak network-yeetus, client `loom` (keycloak/realms.yaml). The `loom` group lets people in, and `loom-admin` makes them instance admins.
- **Updates:** fast lane. Both images follow `:main`, and updater.yaml restarts whichever moved (docs/updates.md).
- **Network:** networkpolicy.yaml. The agent reaches the server, the cluster's Ollama and public HTTPS (model providers, Gitea), and nothing else.

## Secrets

Three SOPS files, made in one go with Loom's `deploy/make-infra-secrets` (it only runs in a terminal and never prints a value):

| File | Holds |
|---|---|
| `secret.sops.yaml` | `loom-env`: the OIDC client secret, the agent's token, the Web Push key |
| `agent-seeds.sops.yaml` | `loom-agent-seeds`: the agent's private key seeds |
| `../keycloak/loom-client.sops.yaml` | the same OIDC client secret, for keycloak-config-cli |

The agent seeds are the one secret that can't be remade: losing every copy means the assistant can no longer open projects (Loom's docs/runbooks/lost-agent-key.md). They're in git history (encrypted) and in Borg with the rest of the repo. Rolling them over is docs/runbooks/agent-key.md.

## After the first deploy

1. Gitea OAuth app, so boards can link to Gitea: in Gitea, Settings → Applications → OAuth2 applications, name `Loom`, redirect URI `https://loom.yeetus.net/gitea/callback`, untick "Confidential client". Put the client ID in deployment.yaml (`LOOM_GITEA_CLIENT_ID`). It has no secret.
2. Add people to the `loom` group in Keycloak (network-yeetus).
3. A model provider is added in Loom's settings, not here. The cluster's Ollama is `http://ollama.ollama.svc.cluster.local:11434`.
