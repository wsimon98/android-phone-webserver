# webserver-common.sh - sourced by every script in ~/bin. Not run on its own.
#
# Scripts get started from places with a thin environment: Termux:Boot, cron, Android's
# JobScheduler, a Termux:Widget shortcut. So never trust PATH or HOME as given: set them
# to Termux's real paths. (A proot Debian shell on the same phone shares the files but
# NOT PATH/HOME, and a bare "nginx" or "pip" can silently run the wrong program.)

export PREFIX=/data/data/com.termux/files/usr
export HOME=/data/data/com.termux/files/home
export PATH="$PREFIX/bin:$HOME/bin:$PATH"
export TMPDIR="${TMPDIR:-$PREFIX/tmp}"

ETC="$HOME/etc"
LOGS="$HOME/logs"
RUN="$HOME/run"
APPS="$HOME/apps"
SITES_MAP="$ETC/sites.map"
APPS_MAP="$ETC/apps.map"

# defaults, overridden by ~/etc/webserver.conf
WEBROOT=/storage/emulated/0/WEBSERVER
BACKUP_DIR=/storage/emulated/0/WEBSERVER-backups
FRONT_PORT=8080
FRONT_TLS_PORT=8443
FIRST_SITE_PORT=8101
APP_PORT_OFFSET=20000
RESERVED_PORTS="8022 3306 5037"
TUNNEL_NAME=phone-server
# shellcheck disable=SC1091
[ -f "$ETC/webserver.conf" ] && . "$ETC/webserver.conf"

mkdir -p "$ETC" "$LOGS" "$RUN" "$APPS"
# Long-running scripts must not sit in a folder that may be deleted or unmounted later.
cd "$HOME" 2>/dev/null || true

ts()  { date '+%Y-%m-%d %H:%M:%S'; }

# alive <pattern> - is a process whose command line contains <pattern> running?
# Two traps this avoids:
#  * nginx shows up as "nginx: master process", php-fpm as "php-fpm: master", and
#    `pgrep -x` misses several daemons on Android. So match the command line.
#  * `pgrep -f`/`pkill -f` also match the shell running this very check (its own
#    command line contains the pattern). Skip ourselves and our parent.
alive() {
    local p
    for p in $(pgrep -f "$1" 2>/dev/null); do
        [ "$p" = "$$" ] || [ "$p" = "$PPID" ] && continue
        return 0
    done
    return 1
}

# start_bg <logfile> <command...> - start detached, so it survives the shell or
# ssh session that launched it.
start_bg() {
    local log="$1"; shift
    setsid nohup "$@" >> "$log" 2>&1 < /dev/null &
}

# take_lock <name> - single-instance lock (mkdir is atomic; flock is unreliable on
# Android storage). A lock older than 5 minutes is stale: SIGKILL skips EXIT traps.
take_lock() {
    local lock="$RUN/.$1.lock" age
    if ! mkdir "$lock" 2>/dev/null; then
        age=$(( $(date +%s) - $(stat -c %Y "$lock" 2>/dev/null || echo 0) ))
        [ "$age" -gt 300 ] || return 1
        rmdir "$lock" 2>/dev/null
        mkdir "$lock" 2>/dev/null || return 1
    fi
    # shellcheck disable=SC2064
    trap "rmdir '$lock' 2>/dev/null" EXIT INT TERM
    return 0
}

# site_kind <folder> - how a site folder is served.
#   python : has app.py            -> run as a Python app, nginx proxies to it
#   node   : has package.json      -> run as a Node app, nginx proxies to it
#   web    : anything else         -> nginx serves the files; .php runs through php-fpm
site_kind() {
    if   [ -f "$1/app.py" ];       then echo python
    elif [ -f "$1/package.json" ]; then echo node
    else echo web
    fi
}

# docroot <folder> - a site's public folder: <folder>/html if it exists, else the folder.
docroot() {
    if [ -d "$1/html" ]; then echo "$1/html"; else echo "$1"; fi
}

# is_site_name <name> - folder names that become sites (letters, digits, - and _ only,
# not starting with _ or .)
is_site_name() {
    case "$1" in
        _*|.*|'') return 1 ;;
        *[!A-Za-z0-9_-]*) return 1 ;;
    esac
    return 0
}
