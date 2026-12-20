# Cats

https://cats.yeetus.net: photos and videos of very good cats (radu/yeetus, `apps/cats` and `apps/cats-api`).
Anyone can look. People in the network-yeetus `cats` group add their cats and upload to them; whoever adds a cat
owns it, and every owner of a cat may upload to it, delete anything on it, rename it, pick its cover, add and
remove owners, and delete it. A cat always keeps one owner. People in `cats-admins` may do all of that with any
cat. It replaces the old galleries in `legacy-web`.

- `deployment.yaml`: three parts, one copy each, on whichever of the thinkcentre and fuji holds the
  `ha.radunenu.com/cats` label, because they share `/srv/ha/cats` (`/home/main/storage/cats` on the thinkcentre's
  4 TB disk, copied to fuji by site-failover):
  - `cats-web`: nginx with the site and `media/`, by exact file names only.
  - `cats-api`: `/api`, the uploads (tus, resumable, 32 MB pieces) and everything about cats and owners.
  - `cats-worker`: makes `media/` from `originals/`, one file at a time. It can reach nothing but its Postgres.
    Photos are written again by sharp without metadata, and videos encoded again by ffmpeg as H.264, at most
    1080p. The originals are kept and never served.
  Limits: 20 GB per person, 50 MB per photo, 1 GB and 3 minutes per video, and no uploads once the disk is down to
  300 GB free.
- `database.yaml`: its Postgres (CloudNativePG, one instance in each site, the primary follows the site), and the
  hourly dump into fuji's Borg folder.
- `ingress.yaml`: `/api` to cats-api, everything else to cats-web. Cloudflare's proxy stays on (uploads go in
  pieces under its 100 MB limit, and videos are about 90 MB at most).
- `networkpolicy.yaml`: in only from Traefik, monitoring, CNPG and the nodes. Out: the site nowhere; the API to
  its Postgres and 443 (Keycloak's keys); the worker only to its Postgres; the import only to legacy-web.
- `import.yaml`: brings Aki and Kairi over from the old galleries, once (see below).
- `updater.yaml`: the fast lane. CI publishes `yeetus-cats:main` and `yeetus-cats-api:main` after the tests pass;
  this restarts what changed within 5 minutes.
- Sign-in is the `cats` client in `keycloak/realms.yaml`: public, PKCE, behind the usual gate. The `cats` group
  gives `cats:access`, `cats-admins` gives `cats:access` and `cats:admin`. Members are added in Keycloak's admin
  UI, like the other groups.

Backups: the database hourly through fuji's Borg. The folder goes with the thinkcentre's Borg backup of `/home`,
except `incoming/` (unfinished uploads).

## First-time setup

1. radu/yeetus with `apps/cats` merged, so its CI publishes the two images. Until then the pods can't pull.
2. On the thinkcentre, the folder on the 4 TB disk, owned by the API's user. Only by hand: while the disk isn't
   mounted the folder isn't there, so the pods stay Pending instead of starting on an empty folder.

   ```sh
   sudo install -d -o 1000 -g 1000 -m 0750 /home/main/storage/cats
   ```

3. dotfiles: `cats` in `dotfiles.siteFailover.services` on the thinkcentre (initial) and fuji. That makes
   `/srv/ha/cats` and the label once both have rebuilt; until then the pods stay Pending.
4. This folder, the `cats` client and groups (`keycloak/realms.yaml`) and the Home tile (`keycloak/home-catalog.yaml`).
   After the first sync, `cats-import` brings Aki (31 photos, 4 videos) and Kairi (17, 5) in, and the worker
   makes them in a few minutes.
5. In Keycloak's admin UI (network-yeetus): radu into `cats-admins`; luca, and anyone else who'll upload, into `cats`.
6. The imported cats have no owners yet. radu signs in at cats.yeetus.net, opens Kairi's Edit page and adds
   `radu`. Once luca has signed in to cats once, radu adds `luca` on Aki's Edit page. When the other Luca has
   an account, add them to Kairi the same way, and radu can leave.
7. Once both are there, a follow-up removes the import Job, the old galleries from `legacy-web` (cats-landing,
   cats-gallery, the cats.yeetus.net vhost, the import's way in) and `sites/cats` from its folder.

## Taking something down

Signed in as radu (cats-admins), open the photo or video and delete it, or delete the whole cat on its Edit page.
That removes the files at once. Cloudflare may still hand out its copy for up to a day.
