# 3. Your sites

## The WEBSERVER folder

On the phone's storage (where `Download`, `DCIM` and `Pictures` are) there is now a
folder called **`WEBSERVER`**. Every folder inside it is one website:

```
WEBSERVER/
  hello/          index.html, style.css ...        a plain site
  blog/           index.php, images/ ...            a PHP site
  shop/
    html/         the public part                   (optional, see below)
    private/      config, passwords, data           never served
  api/            app.py, requirements.txt          a Python app
  chat/           package.json, server.js           a Node app
  _old-site/      starts with _ : ignored           (handy for switching a site off)
```

You can put files there however you like: a file manager app, a USB cable from a
computer, `git clone` in Termux, or a sync app (Syncthing, FolderSync, ...).

Folder names: letters, numbers, `-` and `_` only. A name starting with `_` or `.` is
ignored.

Within about 20 seconds of a new folder appearing, it becomes a site with its own port.
`webctl status` shows the address. Don't want to wait? `webctl rescan`.

## Public and private files

* If the site folder has an **`html/`** sub-folder, only `html/` is public. Everything
  else in the site folder (for example `private/`, notes, a database file) is not served.
* If there is no `html/`, the whole folder is public, **except** a sub-folder named
  `private/` and any file or folder starting with `.` (like `.git` or `.env`).

For PHP, the path of the site's `private/` folder is in `$_SERVER['SITE_PRIVATE']`, so
code can read config and passwords from there without hard-coding paths. Node apps get
the same path in the `SITE_PRIVATE` environment variable.

## Site types

Detected from what is in the folder, checked again every 20 seconds (drop an `app.py`
into a site and it turns into a Python app):

| Folder contains | Type | Served by |
|---|---|---|
| `app.py` | Python app | gunicorn or python3, behind nginx ([5. Python](05-python.md)) |
| `package.json` | Node app | `npm start`, behind nginx ([6. Node](06-node.md)) |
| anything else | web | nginx serves the files; `.php` runs in PHP ([4. PHP](04-php-mariadb.md)) |

## Ports and sites.map

Every site gets its own port. They are recorded in `~/etc/sites.map` in Termux:

```
# <folder>  <port>  <hostnames, comma separated, or "-" for local only>
hello            8101   -
blog             8102   blog.example.com
shop             8103   example.com,www.example.com
```

* New folders are added automatically with the next free port and `-` (local only).
* Ports never change once given, so bookmarks keep working. You may edit a port by hand.
* The **hostname** column is what makes a site public. Edit it by hand, or use
  `webctl publish <site> <hostname>`, which also creates the DNS record when you use your
  own Cloudflare tunnel ([option A1](07-cloudflare-tunnel.md)).
* A folder that is deleted stays in `sites.map` (so it keeps its port if it comes back)
  but is skipped. Delete the line to forget it.

To edit in Termux: `nano ~/etc/sites.map` (save with Ctrl+O, Enter; exit with Ctrl+X).
Changes are picked up within 20 seconds.

### The front door: port 8080

Every site that has a hostname also answers on port **8080**, by name. That is the one
port you forward if you use your router ([option B](08-port-forwarding.md)). A request
for a name that no site has gets a 404.

## Seeing what's happening

```
webctl status          services, sites, ports, HTTP status
webctl logs            server logs (watchdog, nginx errors, tunnel)
webctl logs blog       the blog site's visitors and, for apps, its output
```

Logs live in `~/logs/` in Termux.

## Extra nginx settings for one site

Need a redirect, a password, a download folder? Write plain nginx directives in
`~/etc/nginx-extra/<site>.conf`; they are added inside that site's `server { }` block.
Example, password-protecting a site (`pkg install apache2` gives you `htpasswd`):

```
# ~/etc/nginx-extra/family.conf
auth_basic "Family only";
auth_basic_user_file /data/data/com.termux/files/home/etc/family.htpasswd;
```

Then `webctl rescan`. If nginx rejects your directives, the old config stays active and
`webctl rescan` prints nginx's error.

Next: [4. PHP and MariaDB](04-php-mariadb.md)
