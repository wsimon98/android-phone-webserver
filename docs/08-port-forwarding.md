# 8. Option B: port forwarding on your home router

Visitors connect straight to your home's public IP address; your router passes the
connection to the phone. No Cloudflare (or anyone else) in the middle.

Know the limits before you start:

* **It only works while the phone is on your home Wi-Fi.** Take the phone elsewhere, or
  let it fall back to mobile data, and the sites are unreachable. Mobile networks never
  allow incoming connections. (The Cloudflare tunnel, option A, works anywhere.)
* **Your internet connection needs its own public IPv4 address.** Many don't have one
  ("CGNAT"): most 5G/LTE home internet (T-Mobile, Verizon, ...), Starlink, and some fibre
  and apartment networks. Check below.
* Your home IP address can change; you'll need dynamic DNS (below).
* Apps without root cannot use ports 80 and 443 on the phone, so the router translates:
  outside port 80 → phone port 8080, outside 443 → phone 8443.
* You handle HTTPS certificates yourself (below; free with Let's Encrypt).

You can run this **and** the Cloudflare tunnel at the same time.

## B1. Do you have a public IP? (CGNAT check)

1. In your router's admin page (often http://192.168.1.1 or http://192.168.0.1; it's on a
   sticker on the router) find the **WAN** / **Internet** IP address.
2. In Termux run: `curl -s https://cloudflare.com/cdn-cgi/trace | grep ip=`

If the two are the **same**, you're good. If they differ, or the router's WAN IP starts
with `100.64.` to `100.127.`, `10.`, `172.16.` to `172.31.` or `192.168.`, you're behind
CGNAT: port forwarding cannot work. Use [the Cloudflare tunnel](07-cloudflare-tunnel.md)
(or ask your provider for a public IP, sometimes a paid extra).

## B2. Fixed address for the phone

Do [step 1.4](01-phone-setup.md#14-give-the-phone-a-fixed-address-on-your-wi-fi): phone
MAC (not random) for your Wi-Fi, and a DHCP reservation on the router.

## B3. The forwarding rules

In the router's admin page, look for **Port forwarding** (also "Virtual server", "NAT",
"Applications & Gaming"). Add:

| Name | External port | Internal IP | Internal port | Protocol |
|---|---|---|---|---|
| web | 80 | the phone's IP | 8080 | TCP |
| web-tls | 443 | the phone's IP | 8443 | TCP |

Port 8080 is the "front door" (see [3. Your sites](03-your-sites.md#the-front-door-port-8080)):
it serves each site by its hostname from `sites.map`. **Never** forward 8022 (SSH),
3306 (database) or a site's own port.

## B4. Point your domain at your home

**Option 1, your domain's DNS is on Cloudflare** (you can use Cloudflare for DNS only,
without the tunnel):

1. In Cloudflare DNS add an **A** record for each hostname (`example.com`, `www`, `blog`...)
   with any IP for now, and the cloud icon **grey** ("DNS only").
2. Create an API token: My Profile → API Tokens → Create Token → template
   **"Edit zone DNS"** → Zone Resources: your domain → Create. Copy it.
3. In Termux, create `~/etc/ddns.conf`:

   ```
   nano ~/etc/ddns.conf
   ```

   ```
   CF_API_TOKEN=paste-the-token-here
   CF_ZONE=example.com
   CF_RECORDS="example.com www.example.com blog.example.com"
   ```

   then `chmod 600 ~/etc/ddns.conf` and test with `ddns-cloudflare`. It prints each record
   it set to your current IP.
4. Keep it updated every 5 minutes: `crontab -e` and add the line

   ```
   */5 * * * * $HOME/bin/ddns-cloudflare >> $HOME/logs/ddns.log 2>&1
   ```

**Option 2, any other DNS provider:** many routers have built-in dynamic DNS
(DuckDNS, No-IP, Dynu...). Set it up there, then make your domain's records a **CNAME**
to that dynamic name (e.g. `www` → `myhome.duckdns.org`).

Then put the hostnames in `~/etc/sites.map` (third column), e.g.
`blog  8102  blog.example.com`. You can test plain HTTP now: `http://blog.example.com`.

## B5. HTTPS with Let's Encrypt

Easiest with Cloudflare DNS (option 1 above): the certificate is proven through DNS, so it
works even if your provider blocks port 80, and one certificate covers all subdomains.

Install `acme.sh` (a small certificate tool) in Termux:

```
pkg install -y git openssl
git clone --depth 1 https://github.com/acmesh-official/acme.sh ~/acme.sh-src
cd ~/acme.sh-src && ./acme.sh --install --home ~/.acme.sh --accountemail you@example.com
cd ~ && exec bash      # reload the shell so the acme.sh command exists
```

Issue a certificate for your domain and all its subdomains, using the same kind of
Cloudflare token as above:

```
export CF_Token="paste-the-token-here"
~/.acme.sh/acme.sh --issue --server letsencrypt --dns dns_cf -d example.com -d '*.example.com'
mkdir -p ~/etc/ssl
~/.acme.sh/acme.sh --install-cert -d example.com \
    --fullchain-file ~/etc/ssl/fullchain.pem \
    --key-file ~/etc/ssl/privkey.pem \
    --reloadcmd "nginx -s reload"
chmod 600 ~/etc/ssl/privkey.pem
webctl rescan
```

`webctl rescan` sees the certificate and turns on HTTPS on port 8443 for every site that
has a hostname. acme.sh added itself to cron and renews the certificate automatically
(every ~60 days) and reloads nginx.

No Cloudflare DNS? acme.sh supports 150+ DNS providers (`--dns dns_<provider>`, see its
wiki), or use HTTP validation for one site at a time:
`acme.sh --issue -d blog.example.com -w /storage/emulated/0/WEBSERVER/blog` (the site's
public folder; needs outside port 80 forwarded to 8080).

## B6. Test from outside

Your router may not let you reach your own public address from inside your network
("NAT loopback"). Test from a phone on mobile data, Wi-Fi off: `https://blog.example.com`.

## Security notes

* Only 80 and 443 are forwarded; SSH and the database stay private.
* Keep the software updated (`webctl update`) since the phone is directly on the internet.
* Bots will start probing within minutes. That's normal; `webctl logs <site>` will show them.

Next: [9. Keep it running](09-keep-it-running.md)
