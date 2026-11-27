# 12. How it works

For anyone who wants to change the setup. Everything is short bash scripts; read them.

## Paths

| | Path |
|---|---|
| Termux "root" | `/data/data/com.termux/files/` |
| `$PREFIX` (Termux's `/usr`) | `/data/data/com.termux/files/usr` |
| `$HOME` / `~` | `/data/data/com.termux/files/home` |
| Sites | `/storage/emulated/0/WEBSERVER/<site>/` |
| Settings | `~/etc/webserver.conf`, `~/etc/sites.map` |
| Generated | `$PREFIX/etc/nginx/sites-auto.conf`, `~/etc/apps.map`, `~/.cloudflared/config.yml` |
| Per-site nginx extras | `~/etc/nginx-extra/<site>.conf` (yours, never generated) |
| Node app copies | `~/apps/<site>/` |
| State (pids, fingerprints, locks) | `~/run/` |
| Logs | `~/logs/` |
| Boot script | `~/.termux/boot/00-webserver` |

## Request flow

```
                    Cloudflare tunnel                     port forwarding
                    hostname -> localhost:<site port>     :80 -> :8080, :443 -> :8443
                                  |                                 |
                                  v                                 v
nginx   :<site port>  one server block per site       :8080 / :8443  same blocks, by hostname
          |                         |                          |
     static files          *.php -> php-fpm (unix socket)    proxy -> 127.0.0.1:<port+20000>
                                    |                               |
                                 MariaDB (unix socket)        gunicorn / python3 / npm start
```

Every site has **one** nginx `server` block that listens on its own port and, if it has
hostnames, also on the front-door ports. So the tunnel and port forwarding reach exactly
the same configuration.

## The scripts (`bin/`, installed to `~/bin`)

| Script | Job | Run by |
|---|---|---|
| `webserver-common.sh` | shared settings and helpers (sets PATH/HOME, loads `webserver.conf`, `alive`, locks, site-kind detection) | sourced by all |
| `gen-sites` | adds new folders to `sites.map`; writes the nginx config and `apps.map`; tests and reloads nginx (rolls back a bad config) | site-watch, `webctl` |
| `app-supervisor` | starts/restarts/stops Python and Node apps; installs requirements; restarts on file changes | site-watch (every 20 s) |
| `site-watch` | endless loop: re-runs gen-sites/gen-cf-ingress when folders or sites.map change; runs app-supervisor | ensure-services |
| `gen-cf-ingress` | writes `~/.cloudflared/config.yml` from `sites.map`; restarts cloudflared when routes change | site-watch, `webctl` |
| `cf-tunnel` | runs cloudflared with the token (A2) or config (A1), or exits quietly if neither exists | ensure-services |
| `ensure-services` | starts whatever is down: sshd, MariaDB, php-fpm, nginx, tunnel, site-watch, crond | boot, watchdog, cron, `webctl start` |
| `watchdog` / `watchdog-install` | Android JobScheduler job (every 15 min) that runs ensure-services | Android |
| `safe-update` | detached, backed-up, config-preserving package upgrade with restart and site check | `webctl update` |
| `backup-now` | settings + database dump (+ sites), secrets excluded, keeps 10 | `webctl backup`, cron |
| `ddns-cloudflare` | updates Cloudflare A records to your current public IP | cron (option B) |
| `webctl` | everyday commands | you |

## Design rules the scripts follow (keep them if you change things)

* **One start path.** Boot, watchdog, cron and `webctl start` all run `ensure-services`.
  Anything started elsewhere won't come back after Android kills it.
* **Idempotent.** Every script can run at any time, any number of times. Locks
  (`mkdir`-based, stale after 5 minutes) stop overlapping runs from starting duplicates.
* **Full paths, explicit environment.** Cron, JobScheduler and Termux:Boot start scripts
  with a minimal environment; `webserver-common.sh` sets `PATH`, `HOME` and `PREFIX`.
* **Detect liveness by what's unique.** Command lines (`nginx: master`, `bin/site-watch`)
  and, for apps, the port in the process's environment, not `pgrep -x` and not pidfiles
  alone (PIDs are reused after a reboot).
* **Never `pkill -f`.** Kill exact PIDs, skipping the script's own PID and its parent.
* **Polling, not inotify**, on shared storage.
* **Generated files say so** at the top; the source of truth is `sites.map`.
* **Fail safe.** A bad nginx config is rolled back; an unconfigured tunnel exits quietly;
  secrets never go to shared storage.

## Changing ports, offsets and folders

All in `~/etc/webserver.conf`; see [2. Install](02-install.md#settings-you-might-change).
After a change: `webctl restart`.
