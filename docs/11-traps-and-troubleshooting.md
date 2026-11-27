# 11. Traps and troubleshooting

## Traps: things that broke on a real phone

Each of these cost real downtime or hours of debugging. The scripts already avoid them;
they're here so you avoid them too when you type commands yourself.

**`pkg upgrade` can take the whole server down, SSH included.** Use `webctl update`.
See [10](10-updates-and-backups.md).

**`pkill -f something` / `pgrep -f something` can kill your own shell or script**,
because your own command line contains "something" too. Kill by exact PID instead:
`pgrep -fa cloudflared` shows PIDs with their command lines; then `kill <pid>`.

**`pgrep -x nginx` finds nothing even when nginx runs.** nginx renames itself to
`nginx: master process`, php-fpm to `php-fpm: master process`, and `pgrep -x` misses
other daemons on Android too. Match on the command line (`pgrep -f 'nginx: master'`).

**Android's shared storage (where `WEBSERVER` lives) is a strange filesystem (FUSE):**

* no symlinks (so `npm install` and Python virtualenvs fail there; that's why Node apps
  are copied into Termux's home);
* `chmod` does nothing; everything looks writable;
* no file locking (keep SQLite databases in `~/data`, not in `WEBSERVER`);
* file-change notifications (inotify) are unreliable, hence the 20-second polling;
* `sendfile` can serve stale or cut-off files, so nginx has `sendfile off`;
* the same folder appears as `/storage/emulated/0`, `/sdcard` and `/mnt/sdcard`, and
  tools comparing paths or inodes can see them as different. Always use
  `/storage/emulated/0/...`.

**A second Linux on the same phone (proot-distro Debian, Ubuntu...) shares the files
but not `PATH` or `HOME`.** Running `nginx`, `pip` or `cloudflared` from inside it runs
*its* copy with *its* config, not Termux's. `cloudflared tunnel login` run there saves
`cert.pem` to the wrong home. Run server commands from a plain Termux session, or with
full paths: `/data/data/com.termux/files/usr/bin/nginx`.

**`mariadb` without `-u root`** logs you in as an anonymous user with no rights (the
installer removes those accounts, but a fresh MariaDB has them). Always `mariadb -u root`.

**`pm grant` / `pm revoke` on Termux (via adb) force-stops Termux** and every site with
it. Grant permissions from the Settings app instead.

**Ports below 1024 are impossible without root.** That's why sites use 8080/8101+ and
port forwarding maps 80→8080, 443→8443.

**`termux-job-scheduler --network none` silently registers nothing** in some Termux:API
versions (exit code 0, no output, and it cancels the existing job). `watchdog-install`
uses `--network any` on purpose; check with `termux-job-scheduler -p`.

**Cloudflare caches CSS/JS for hours.** Change the link (`app.js?v=2`) or purge the cache.

**Mixed app sources.** Termux from F-Droid with Termux:Boot from GitHub (or the Play
Store) don't work together. See [1.1](01-phone-setup.md#11-install-termux-and-its-add-ons-from-f-droid-or-github-not-the-play-store).

## Troubleshooting

Start with `webctl status`; it shows what's down and every site's HTTP status.

| Symptom | Look at | Usual cause |
|---|---|---|
| nothing loads, even on Wi-Fi | `webctl status` | server not running: `webctl start`; phone asleep/killed: see [9](09-keep-it-running.md) |
| works on the phone, not from a laptop | phone's IP | wrong IP (it changed? see [1.4](01-phone-setup.md#14-give-the-phone-a-fixed-address-on-your-wi-fi)); laptop on a guest network |
| new folder doesn't appear | `webctl rescan` | name has spaces or other characters; starts with `_` or `.` |
| **403 Forbidden** | the site folder | no `index.html` / `index.php` in the public folder |
| **404** on the hostname but the port works | `~/etc/sites.map` | hostname not in the third column, or typo |
| **502 Bad Gateway** | `webctl logs <site>` | the Python/Node app crashed or doesn't listen on `PORT`; PHP: php-fpm down (`webctl start`) |
| PHP shows a blank page | `~/logs/php-fpm.log`, `~/logs/nginx-error.log` | a PHP error |
| tunnel: Cloudflare error 1033 | `~/logs/cloudflared.log` | cloudflared not running or not connected |
| tunnel: error 502 from Cloudflare | `webctl status` | the hostname points at a port where nothing answers |
| `webctl publish` DNS error | the message | hostname not in a domain on your Cloudflare account, or a DNS record with that name already exists (delete it in the dashboard) |
| port forwarding works from mobile data, not at home | | your router has no NAT loopback: test with the phone IP at home |
| died after a while | `~/logs/watchdog.log`, `~/logs/kill-evidence.log` | battery settings or phantom process killer, see [9](09-keep-it-running.md) |
| `nginx: [emerg]` after an edit | `webctl rescan` output | a mistake in `~/etc/nginx-extra/*.conf`; the previous config stays active until fixed |

All logs are in `~/logs/`. `webctl logs` shows the main ones at once.

Next: [12. How it works](12-how-it-works.md)
