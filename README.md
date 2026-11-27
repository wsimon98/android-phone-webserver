# Android Phone Web Server

Turn an Android phone into a real web server: plain HTML sites, PHP + MariaDB (the
"LAMP" kind of site), Python (Flask) and Node apps. Put it on the internet with a free
Cloudflare tunnel that works on any network, even mobile data away from home, or with
classic port forwarding on your home router.

No root. No PC needed once it is set up. Everything runs inside **Termux**.

This setup ran a dozen public sites from a Samsung Galaxy S24 (Android 16) for months.
Every warning in this guide comes from something that actually broke on that phone.

## How it works, in one picture

```
 Visitors ──► Cloudflare ──tunnel──► cloudflared ─┐
                                                  │        on the phone, inside Termux
 Visitors ──► your router :80/:443 ─────────────► nginx ──┬── WEBSERVER/blog/      (HTML, CSS, JS)
                                                          ├── WEBSERVER/shop/      (PHP ──► MariaDB)
                                                          ├── WEBSERVER/api/       (Python app)
                                                          └── WEBSERVER/chat/      (Node app)
```

You drop each site into its own folder inside **`WEBSERVER`** on the phone's storage,
next to `Download`, `Pictures` and the rest. Within about 20 seconds the site is live on
your Wi-Fi at `http://<phone-ip>:<port>`. One command puts it on the internet at your own
domain.

| Put this in the folder | You get |
|---|---|
| `index.html`, CSS, JS, images | a normal website |
| `.php` files | PHP, with MariaDB or SQLite if you want a database |
| `app.py` | a Python app (Flask runs under gunicorn) |
| `package.json` | a Node app (`npm start`) |

## What you need

* An Android phone, Android 9 or newer (Android 12+ needs one extra setting, covered in step 1).
  An old phone you no longer use is ideal.
* A charger it can stay plugged into, and Wi-Fi.
* For the internet: a domain name on a free Cloudflare account (option A), **or** a home
  internet connection with a real public IP address you can port-forward (option B).
  Want to try it first? Cloudflare's "quick tunnel" gives you a temporary public address
  with no account at all.

## The steps

1. [Phone setup](docs/01-phone-setup.md): install Termux and its add-ons from the right
   place, and stop Android from killing the server. **Don't skip this.**
2. [Install](docs/02-install.md): one script installs everything and starts the server.
3. [Your sites](docs/03-your-sites.md): the `WEBSERVER` folder, ports, and `sites.map`.
4. Site types:
   * [PHP and MariaDB](docs/04-php-mariadb.md)
   * [Python](docs/05-python.md)
   * [Node](docs/06-node.md)
5. Putting it on the internet, pick one (or both):
   * **A. [Cloudflare tunnel](docs/07-cloudflare-tunnel.md)** (recommended): no router
     changes, no public IP needed, keeps working on mobile data away from home.
   * **B. [Port forwarding](docs/08-port-forwarding.md)**: no third party in the middle,
     but it only works while the phone is on your home network, and not at all if your
     internet provider uses CGNAT (most 5G home internet and Starlink do).
6. [Keep it running](docs/09-keep-it-running.md): reboot, crashes, and Android's killers.
7. [Updates and backups](docs/10-updates-and-backups.md): how to update without
   knocking the server offline.
8. [Traps and troubleshooting](docs/11-traps-and-troubleshooting.md): everything that
   broke and how to fix it.
9. [How it works](docs/12-how-it-works.md): every script and config file explained, if
   you want to change things.

## Everyday commands (in Termux)

```
webctl status                    # what is running, every site and its address
webctl publish blog example.com  # put the "blog" folder on the internet (Cloudflare tunnel)
webctl rescan                    # pick up changes right now instead of in ~20 seconds
webctl logs blog                 # recent log lines for one site
webctl update                    # safely update all software (backup first, then upgrade)
webctl backup --with-sites       # back up settings, databases and all sites
```

## Honest limits

* A phone is fine for personal sites, portfolios, small business pages, home dashboards
  and hobby apps. It is not for heavy traffic. Your home upload speed and Cloudflare's
  caching matter more than the phone's speed.
* Keep the phone plugged in, cool, and out of direct sun. Turn on your phone's battery
  protection (e.g. Samsung's "Protect battery") so it doesn't sit at 100% all the time.
* Cloudflare's free plan is for websites. Serving lots of large video files through it
  is against their terms.
* This exposes a computer to the internet. Only the web ports are ever published; the
  guide shows how to keep SSH and the database private. Keep it updated.

## What's in this repo

```
install.sh        the installer (run it inside Termux)
bin/              the scripts that run the server (installed into ~/bin)
boot/             the start-at-boot script (installed into ~/.termux/boot)
config/           nginx.conf and webserver.conf templates
examples/         sample sites: hello (HTML), php-demo, python-demo, node-demo
docs/             the guide
```
