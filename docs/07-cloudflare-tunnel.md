# 7. Option A: Cloudflare tunnel (recommended)

The phone makes an **outgoing** connection to Cloudflare and keeps it open. Visitors go to
Cloudflare, and Cloudflare sends their requests down that connection to the phone.

Why this is the easy option:

* Nothing to change on your router; no ports opened.
* Works behind CGNAT (most 5G/LTE home internet, Starlink, many apartment networks),
  where port forwarding is impossible.
* Works on **any** network: home Wi-Fi, mobile data, a hotspot, a friend's Wi-Fi. Your
  domain points at Cloudflare, never at the phone's IP, so when the phone changes network
  the tunnel just reconnects within seconds and nothing else has to change.
* Free HTTPS certificates, handled by Cloudflare.

The catch: Cloudflare sees your traffic (it decrypts and re-encrypts it), and networks
that block most outgoing connections (some school or office Wi-Fi, hotel login pages)
can stop the tunnel.

Install: `bash install.sh --cloudflared`. Use Termux's `cloudflared` package, not a Linux
download from Cloudflare's site: Termux's build is made for Android.

There are three ways to use it. Start with A0 to see it work, then set up A1 or A2.

---

## A0. Quick test: no account, temporary address

```
cloudflared tunnel --url http://localhost:8101
```

(8101 = your site's port from `webctl status`.) After a few seconds it prints an address
like `https://random-words-here.trycloudflare.com`. Open it on any device, anywhere.
Ctrl+C stops it. The address changes every time, so this is for testing only.

---

## Before A1 or A2: a domain on Cloudflare

1. Create a free account at https://dash.cloudflare.com.
2. Add your domain ("Add a site") and choose the **Free** plan.
3. Cloudflare shows two **nameservers**. At the company you bought the domain from
   (the registrar), replace the domain's nameservers with those two.
   Or buy the domain from Cloudflare directly, then this step is done for you.
4. Wait until Cloudflare says the domain is **Active** (minutes to a few hours).

---

## A1. Your own tunnel, managed from the phone (what this guide's scripts automate)

You manage hostnames from the phone with `webctl publish`; the scripts write the tunnel's
config for you. This is how the original phone ran.

One-time setup, in Termux:

```
cloudflared tunnel login
```

It prints a long `https://dash.cloudflare.com/argotunnel?...` link. Open it in the phone's
browser (long-press the link in Termux to copy it), log in, and pick your domain. Termux
then says it saved `cert.pem`.

```
cloudflared tunnel create phone-server
```

(`phone-server` must match `TUNNEL_NAME` in `~/etc/webserver.conf`.) This creates the
tunnel and saves its secret key as `~/.cloudflared/<long-id>.json`. **That file and
`cert.pem` are passwords for your tunnel and domain**: never share them or put them in
`WEBSERVER`.

Now publish a site:

```
webctl publish hello example.com
webctl publish hello www.example.com
webctl publish blog blog.example.com
```

Each `publish`:
1. puts the hostname in `~/etc/sites.map`,
2. creates the DNS record in Cloudflare (`cloudflared tunnel route dns phone-server <hostname>`),
3. rewrites `~/.cloudflared/config.yml` and (re)starts the tunnel.

Give it a minute, then open `https://blog.example.com` from anywhere.

`webctl status` shows `cloudflared running`. Its log: `~/logs/cloudflared.log`.

If you edit `sites.map` by hand instead, run `cloudflared tunnel route dns phone-server <hostname>`
once for each new hostname; the config file is rewritten automatically.

Need to route a hostname to something other than a site folder (another computer on your
network, say)? Put extra ingress rules in `~/etc/cloudflared-extra.yml`, in the same format
as `config.yml`'s `ingress:` items:

```
  - hostname: nas.example.com
    service: http://192.168.1.20:5000
```

---

## A2. A tunnel managed in the Cloudflare dashboard (no command-line login)

Everything is clicked together on Cloudflare's website; the phone only needs a token.
Good if `cloudflared tunnel login` gives you trouble.

1. https://one.dash.cloudflare.com → **Networks → Tunnels → Create a tunnel** →
   **Cloudflared** → give it a name → Save.
2. On the "Install and run connectors" page, any of the commands shown contains
   `--token` followed by a very long string. Copy **just that string**.
3. In Termux (paste the token in place of `PASTE_TOKEN_HERE`):

   ```
   echo 'PASTE_TOKEN_HERE' > ~/etc/cloudflared-token
   chmod 600 ~/etc/cloudflared-token
   webctl start
   ```

   The dashboard should now show the connector as **Healthy**.
4. In the tunnel's **Public Hostname** tab, add one entry per site:
   * Subdomain / Domain: e.g. `blog` . `example.com`
   * Service: **HTTP**, URL `localhost:8102` (the site's port from `webctl status`)

With A2, `webctl publish` only updates `sites.map` and reminds you to add the hostname in
the dashboard; the dashboard is where routing lives.

---

## Things to know

* **Cloudflare caches** `.css`, `.js` and images (by default for a few hours). If a change
  doesn't show up, add a version to the link (`style.css?v=2`), or in the Cloudflare
  dashboard use **Caching → Configuration → Purge Everything**, or turn on Development
  Mode while you work.
* **Real visitor IPs**: nginx is set up to log the visitor's IP from Cloudflare's
  `CF-Connecting-IP` header instead of `127.0.0.1`.
* **Never** route port 8022 (SSH) or 3306 (MariaDB) through the tunnel. `gen-cf-ingress`
  refuses to publish the reserved ports listed in `webserver.conf`.
* **Both at once** is fine: the tunnel and port forwarding can run side by side.
* Stopping the tunnel: delete `~/etc/cloudflared-token` (A2) or `~/.cloudflared/config.yml`
  (A1), then `webctl restart`.

Next: [8. Port forwarding](08-port-forwarding.md), or skip to [9. Keep it running](09-keep-it-running.md)
