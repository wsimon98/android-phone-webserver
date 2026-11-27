#!/data/data/com.termux/files/usr/bin/bash
# install.sh - turn Termux into a web server. Run it from inside Termux:
#
#     pkg install -y git && git clone <this repo> && cd android-phone-webserver && bash install.sh
#
# It asks which parts you want (or pass flags), installs them, copies the scripts into
# ~/bin, and starts everything. Safe to run again: it never overwrites ~/etc/webserver.conf
# or ~/etc/sites.map, and it backs up any config file it replaces (*.orig).
#
#   bash install.sh                    ask for each part
#   bash install.sh --all              everything: PHP, MariaDB, Python, Node, Cloudflare tunnel
#   bash install.sh --php --python     just those (plain HTML sites always work)
#   --php --mariadb --python --node --cloudflared --no-upgrade --yes

set -u
REPO_DIR=$(cd "$(dirname "$0")" && pwd)
PREFIX=/data/data/com.termux/files/usr
H=/data/data/com.termux/files/home

if [ ! -d "$PREFIX" ] || [ "$(command -v pkg)" = "" ]; then
    echo "Run this inside the Termux app (from F-Droid or GitHub, NOT the Play Store build)."
    exit 1
fi

say()  { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m!!  %s\033[0m\n' "$*"; }
ask()  { # ask "question" -> 0 for yes
    [ "$YES" = 1 ] && return 0
    local a; read -r -p "$1 [Y/n] " a < /dev/tty; case "$a" in [nN]*) return 1 ;; *) return 0 ;; esac
}

WANT_PHP=0 WANT_DB=0 WANT_PY=0 WANT_NODE=0 WANT_CF=0 UPGRADE=1 YES=0 PICKED=0
for a in "$@"; do
    case "$a" in
        --all)         WANT_PHP=1 WANT_DB=1 WANT_PY=1 WANT_NODE=1 WANT_CF=1 PICKED=1 ;;
        --php)         WANT_PHP=1 PICKED=1 ;;
        --mariadb)     WANT_DB=1 WANT_PHP=1 PICKED=1 ;;
        --python)      WANT_PY=1 PICKED=1 ;;
        --node)        WANT_NODE=1 PICKED=1 ;;
        --cloudflared) WANT_CF=1 PICKED=1 ;;
        --no-upgrade)  UPGRADE=0 ;;
        --yes|-y)      YES=1 ;;
        *) echo "unknown option: $a"; exit 1 ;;
    esac
done
if [ $PICKED = 0 ]; then
    echo "Plain HTML/CSS/JS sites always work. Pick the extras:"
    ask "PHP (for .php sites)?"                                 && WANT_PHP=1
    ask "MariaDB database (MySQL-compatible, needs PHP)?"        && WANT_DB=1 && WANT_PHP=1
    ask "Python (Flask and other Python web apps)?"             && WANT_PY=1
    ask "Node.js (Express and other Node apps)?"                && WANT_NODE=1
    ask "Cloudflare tunnel (public on the internet, any network)?" && WANT_CF=1
fi

# ---------------------------------------------------------------- storage
say "Shared storage access"
if [ ! -w /storage/emulated/0 ] && [ -d /storage/emulated ]; then
    echo "Android will ask to allow Termux access to your files: tap Allow."
    termux-setup-storage
    for _ in $(seq 1 30); do [ -w /storage/emulated/0 ] && break; sleep 1; done
fi
[ -w /storage/emulated/0 ] || [ ! -d /storage/emulated ] || { warn "No storage access. Run termux-setup-storage, allow it, then run install.sh again."; exit 1; }

# ---------------------------------------------------------------- packages
export DEBIAN_FRONTEND=noninteractive
APT_OPTS="-y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"
say "Updating package lists"
pkg update -y < /dev/null
if [ $UPGRADE = 1 ]; then
    say "Upgrading installed packages (first run on a fresh Termux needs this)"
    # shellcheck disable=SC2086
    apt-get $APT_OPTS full-upgrade < /dev/null
fi

PKGS="nginx curl rsync cronie openssh procps termux-api termux-tools jq tar gzip findutils iproute2 coreutils"
[ $WANT_PHP = 1 ]  && PKGS="$PKGS php php-fpm"
[ $WANT_DB = 1 ]   && PKGS="$PKGS mariadb"
[ $WANT_PY = 1 ]   && PKGS="$PKGS python"
[ $WANT_NODE = 1 ] && PKGS="$PKGS nodejs-lts"
[ $WANT_CF = 1 ]   && PKGS="$PKGS cloudflared"
say "Installing: $PKGS"
# shellcheck disable=SC2086
apt-get $APT_OPTS install $PKGS < /dev/null || { warn "package install failed; fix the error above and run install.sh again"; exit 1; }

if [ $WANT_PY = 1 ]; then
    say "Python: gunicorn + flask"
    pip install -q --upgrade gunicorn flask || warn "pip install failed (try again later: pip install gunicorn flask)"
fi

# ---------------------------------------------------------------- files
say "Installing scripts into ~/bin"
mkdir -p "$H/bin" "$H/etc" "$H/logs" "$H/run" "$H/apps" "$H/.termux/boot" "$H/.shortcuts"
cp "$REPO_DIR"/bin/* "$H/bin/"
chmod 700 "$H"/bin/*
chmod 600 "$H/bin/webserver-common.sh"
cp "$REPO_DIR/boot/00-webserver" "$H/.termux/boot/00-webserver"
cp "$REPO_DIR/boot/00-webserver" "$H/.shortcuts/start-webserver"
chmod 700 "$H/.termux/boot/00-webserver" "$H/.shortcuts/start-webserver"
[ -f "$H/etc/webserver.conf" ] || cp "$REPO_DIR/config/webserver.conf" "$H/etc/webserver.conf"
# shellcheck disable=SC1091
. "$H/bin/webserver-common.sh"

say "nginx config"
NG="$PREFIX/etc/nginx/nginx.conf"
if ! grep -q 'sites-auto.conf' "$NG" 2>/dev/null; then
    [ -f "$NG" ] && cp "$NG" "$NG.orig"
    cp "$REPO_DIR/config/nginx.conf" "$NG"
fi
touch "$PREFIX/etc/nginx/sites-auto.conf"

if [ $WANT_PHP = 1 ]; then
    say "PHP settings"
    # Find the folder PHP scans for extra .ini files; fall back to the main php.ini.
    scan=$(php --ini 2>/dev/null | sed -n 's/^Scan for additional .ini files in: *//p' | tr -d '"')
    ini_dir=$(php --ini 2>/dev/null | sed -n 's/^Configuration File (php.ini) Path: *//p' | tr -d '"')
    tz=$(getprop persist.sys.timezone 2>/dev/null); [ -z "$tz" ] && tz=UTC
    settings="; installed by android-phone-webserver
date.timezone = $tz
memory_limit = 256M
upload_max_filesize = 64M
post_max_size = 64M
mysqli.default_socket = $PREFIX/var/run/mysqld.sock
pdo_mysql.default_socket = $PREFIX/var/run/mysqld.sock"
    if [ -n "$scan" ] && [ "$scan" != "(none)" ]; then
        mkdir -p "$scan"; echo "$settings" > "$scan/99-webserver.ini"; echo "  wrote $scan/99-webserver.ini"
    elif [ -n "$ini_dir" ]; then
        mkdir -p "$ini_dir"
        if ! grep -q 'android-phone-webserver' "$ini_dir/php.ini" 2>/dev/null; then
            [ -f "$ini_dir/php.ini" ] && cp "$ini_dir/php.ini" "$ini_dir/php.ini.orig"
            echo "$settings" >> "$ini_dir/php.ini"; echo "  added settings to $ini_dir/php.ini"
        fi
    fi
    # php-fpm must listen on the socket gen-sites points nginx at
    POOL="$PREFIX/etc/php-fpm.d/www.conf"
    if [ -f "$POOL" ] && ! grep -qE "^listen = $PREFIX/var/run/php-fpm.sock" "$POOL"; then
        cp "$POOL" "$POOL.orig"
        sed -i -E "s#^listen = .*#listen = $PREFIX/var/run/php-fpm.sock#" "$POOL"
        echo "  php-fpm now listens on $PREFIX/var/run/php-fpm.sock"
    fi
fi

if [ $WANT_DB = 1 ]; then
    say "MariaDB"
    mkdir -p "$PREFIX/etc/my.cnf.d"
    # No TCP at all, only the socket file inside Termux's private folder. Reason: the
    # database's root account has no password, and on Android EVERY app on the phone can
    # connect to 127.0.0.1. Other apps cannot reach files inside Termux's folder.
    CNF="$PREFIX/etc/my.cnf.d/00-local-only.cnf"
    new_cnf=$(printf '[mysqld]\n# socket only: see docs/04-php-mariadb.md before changing\nskip-networking\nbind-address = 127.0.0.1')
    if [ "$(cat "$CNF" 2>/dev/null)" != "$new_cnf" ]; then
        echo "$new_cnf" > "$CNF"
        # a running server only reads this at start; ensure-services starts it again below
        mariadb-admin -u root shutdown 2>/dev/null && echo "  restarting MariaDB with socket-only access" && sleep 3
    fi
    if [ ! -d "$PREFIX/var/lib/mysql/mysql" ]; then
        mariadb-install-db --datadir="$PREFIX/var/lib/mysql" > "$H/logs/mariadb-install.log" 2>&1 \
            || warn "mariadb-install-db failed, see ~/logs/mariadb-install.log"
    fi
fi

# ---------------------------------------------------------------- sites folder
say "Sites folder: $WEBROOT"
mkdir -p "$WEBROOT"
if [ -z "$(ls -A "$WEBROOT" 2>/dev/null)" ]; then
    cp -r "$REPO_DIR/examples/hello" "$WEBROOT/hello"
    echo "  added a sample site: $WEBROOT/hello"
fi
[ -f "$SITES_MAP" ] || printf '# <folder>  <port>  <hostnames, comma separated, or "-" for local only>\n' > "$SITES_MAP"

# ---------------------------------------------------------------- cron
say "Cron: run ensure-services every 5 minutes"
if ! crontab -l 2>/dev/null | grep -q 'bin/ensure-services'; then
    (crontab -l 2>/dev/null; echo "*/5 * * * * $H/bin/ensure-services >/dev/null 2>&1") | crontab -
fi

# ---------------------------------------------------------------- start
say "Starting"
"$H/bin/ensure-services"
sleep 3
"$H/bin/gen-sites" > /dev/null
if [ $WANT_DB = 1 ]; then
    # The anonymous accounts let `mariadb` without -u log in with no rights, which only confuses.
    mariadb -u root -e "DELETE FROM mysql.global_priv WHERE User=''; FLUSH PRIVILEGES;" 2>/dev/null \
        && echo "  removed MariaDB's anonymous accounts"
fi
"$H/bin/watchdog-install" 2>&1 | tail -2 || true
echo
"$H/bin/webctl" status

cat <<EOF

Done. Next steps (all in the guide, docs/):
  * Phone settings so Android does not kill the server:      docs/01-phone-setup.md
  * Put it on the internet with a Cloudflare tunnel:          docs/07-cloudflare-tunnel.md
    or with port forwarding on your home router:              docs/08-port-forwarding.md
  * Everyday commands:  webctl status | webctl rescan | webctl logs | webctl update
EOF
