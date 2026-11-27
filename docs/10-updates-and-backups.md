# 10. Updates and backups

## Updating the software: always `webctl update`, never plain `pkg upgrade`

```
webctl update                 # update everything
webctl update php-gd          # install or update one package the same safe way
```

Why not `pkg upgrade`? An upgrade can replace a library that running programs use, and
those programs (sshd included) die. If you typed `pkg upgrade` over SSH, your session dies
halfway, the upgrade may stop half-done, and nothing comes back until you go to the phone.
That happened more than once on the original phone.

`webctl update` (the `safe-update` script):

1. runs in the background, so a dropped connection doesn't stop it;
2. makes a backup first (settings + all databases);
3. upgrades, **keeping your config files** when a package ships a new default;
4. restarts php-fpm, the tunnel and every app, and reloads nginx;
5. upgrades MariaDB's system tables if MariaDB got a new version;
6. loads every site and reports its status.

Follow it with `tail -f ~/logs/safe-update.log`. The last line says `safe-update OK`
or lists what failed.

How often: once a month is reasonable, or when a security fix is announced.

### Updating the Termux app itself

Updating the Termux **app** (from F-Droid) closes it, and with it the server. Afterwards
open Termux once, or wait for the watchdog (up to 15 min). Update the add-ons (Boot, API,
Widget) at the same time, from the same source. Do it when you're near the phone.

### Updating these scripts

```
cd ~/android-phone-webserver && git pull && bash install.sh --no-upgrade --yes
```

## Backups

```
webctl backup                # settings, scripts and every MariaDB database
webctl backup --with-sites   # ...and the whole WEBSERVER folder
```

They go to `WEBSERVER-backups` on the phone's storage (outside `WEBSERVER`, so they are
never served). The newest 10 are kept. Copy them off the phone now and then: a USB cable,
a sync app, or `scp` from a computer.

**Secrets are not in the backup**, because shared storage is readable by any app that has
"All files access". Keep these safe yourself (a password manager works):

* `~/.cloudflared/cert.pem` and `~/.cloudflared/<id>.json` (Cloudflare A1), or
  `~/etc/cloudflared-token` (A2). If you lose them you can always create a new tunnel.
* `~/etc/ddns.conf`, `~/etc/ssl/privkey.pem` (port forwarding).
* Database passwords in your sites' `private/` folders are in the sites backup.

Automatic backups every night at 3:00: `crontab -e` and add

```
0 3 * * * $HOME/bin/backup-now --with-sites >> $HOME/logs/backup.log 2>&1
```

## Restoring, or moving to a new phone

1. On the new phone: [phone setup](01-phone-setup.md) and [install](02-install.md) with
   the same options.
2. Copy the backup files into the new phone's `WEBSERVER-backups` folder.
3. In Termux:

   ```
   cd /data/data/com.termux/files
   tar xzf /storage/emulated/0/WEBSERVER-backups/webserver-<date>.tar.gz   # settings
   tar xzf /storage/emulated/0/WEBSERVER-backups/sites-<date>.tar.gz -C /storage/emulated/0
   mariadb -u root < mariadb-all.sql && rm mariadb-all.sql                    # databases
   crontab crontab.txt && rm crontab.txt
   ```

4. Put your secrets back (tunnel files into `~/.cloudflared/`, `chmod 600` them).
5. `webctl restart` and `webctl status`.

Next: [11. Traps and troubleshooting](11-traps-and-troubleshooting.md)
