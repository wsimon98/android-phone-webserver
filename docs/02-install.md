# 2. Install

Open **Termux** and type these lines (or paste them; long-press in Termux to paste):

```
pkg install -y git
git clone https://github.com/wsimon98/android-phone-webserver
cd android-phone-webserver
bash install.sh
```

The installer:

1. asks Android for access to your files (tap **Allow**);
2. updates Termux's packages (the first run on a fresh Termux takes a few minutes);
3. asks which extras you want: PHP, MariaDB, Python, Node, Cloudflare tunnel.
   Plain HTML sites always work. Say yes to everything if unsure, or run
   `bash install.sh --all` to skip the questions;
4. copies the server scripts to `~/bin` and the boot script to `~/.termux/boot`;
5. creates the **`WEBSERVER`** folder on your phone's storage with a sample site, `hello`;
6. starts everything and prints the address of each site.

At the end you will see something like:

```
Sites (folder: /storage/emulated/0/WEBSERVER)
  SITE             PORT   KIND    HTTP  ADDRESSES
  hello            8101   web     200   http://192.168.1.50:8101
```

Open that address in a browser on any device on the same Wi-Fi. You should see
"Your phone is a web server."

If the address shows `<phone-ip>`, find the phone's IP in Settings → Wi-Fi → your network.

## Run it again any time

`bash install.sh` is safe to re-run, e.g. to add Node later: `bash install.sh --node`.
It never overwrites your `~/etc/webserver.conf` or `~/etc/sites.map`, and it backs up any
system config file it replaces as `*.orig`.

## Getting this repo's updates

```
cd ~/android-phone-webserver && git pull && bash install.sh --no-upgrade --yes
```

`--yes` answers yes to every question; add the same flags you used the first time (for
example `--php --python`) to only keep those parts.

## Settings you might change

`~/etc/webserver.conf`:

| Setting | Default | Meaning |
|---|---|---|
| `WEBROOT` | `/storage/emulated/0/WEBSERVER` | the folder your sites live in |
| `BACKUP_DIR` | `/storage/emulated/0/WEBSERVER-backups` | where `webctl backup` writes |
| `FRONT_PORT` | `8080` | the port that answers for every published hostname |
| `FRONT_TLS_PORT` | `8443` | the same with HTTPS, for port forwarding (option B) |
| `FIRST_SITE_PORT` | `8101` | new sites get ports from here up |
| `TUNNEL_NAME` | `phone-server` | your Cloudflare tunnel's name (option A1) |

After changing it: `webctl restart`.

Next: [3. Your sites](03-your-sites.md)
