# 4. PHP and MariaDB

Install: `bash install.sh --php` (PHP only) or `bash install.sh --mariadb` (PHP + MariaDB).

This is the classic "LAMP" setup with **nginx** in place of Apache (sometimes called
LEMP). nginx is lighter, which matters on a phone, and every site already goes through it.
PHP runs in **php-fpm**; nginx hands it every `.php` request.

## PHP sites

Any site folder with `.php` files just works: put `index.php` in it and open the site.
See `examples/php-demo`.

* If `index.php` is at the top of the public folder, unknown URLs are passed to it
  (what WordPress, Laravel and most PHP apps expect for "pretty" links). Without an
  `index.php`, unknown URLs are a normal 404.
* `$_SERVER['SITE_PRIVATE']` is the path of the site's `private/` folder: put config
  files and passwords there.
* `$_SERVER['SITE_NAME']` is the folder name.

PHP settings changed by the installer (upload size 64 MB, memory 256 MB, your phone's
time zone, the MariaDB socket) live in `$PREFIX/etc/php/conf.d/99-webserver.ini`. Edit
that file, not the main `php.ini`, then `webctl restart`.

Extra PHP modules: `pkg search php` lists them (for example `php-gd` for images,
`php-redis`). Install with `safe-update php-gd`, then `webctl restart`.

## MariaDB (MySQL-compatible database)

MariaDB is set up with **no network access at all** (`skip-networking` in
`$PREFIX/etc/my.cnf.d/00-local-only.cnf`). Programs connect through a socket file inside
Termux's private folder instead.

Why so strict: Termux's MariaDB creates the `root` database account **without a
password**, and on Android every app on the phone can connect to `127.0.0.1`. With
networking on, any app you install could open your database as root. The socket file
lives inside Termux's own folder, which other apps cannot reach.

If an app insists on TCP (`127.0.0.1:3306`), first give root a password
(`ALTER USER 'root'@'localhost' IDENTIFIED BY '...'`, and the same for `'root'@'127.0.0.1'`
and `'root'@'::1'`), then remove the `skip-networking` line and restart MariaDB.
Never forward or tunnel port 3306.

### Your first database

Open the database console in Termux, always with `-u root`:

```
mariadb -u root
```

Create a database and a user for your site. Pick your own password:

```sql
CREATE DATABASE mysite;
CREATE USER 'mysite'@'localhost' IDENTIFIED BY 'pick-a-long-password';
GRANT ALL ON mysite.* TO 'mysite'@'localhost';
EXIT;
```

Put the password in the site's `private/` folder (e.g. `private/db-password.txt`) and
connect from PHP through the socket:

```php
$pdo = new PDO(
    'mysql:unix_socket=/data/data/com.termux/files/usr/var/run/mysqld.sock;dbname=mysite',
    'mysite',
    trim(file_get_contents($_SERVER['SITE_PRIVATE'] . '/db-password.txt'))
);
```

`localhost` as the host also works in most apps (WordPress's `DB_HOST`, for example),
because PHP is set up to use that same socket. `127.0.0.1` does **not** work (that is TCP).

### Installing WordPress (example)

```
cd /storage/emulated/0/WEBSERVER
curl -LO https://wordpress.org/latest.tar.gz
tar xzf latest.tar.gz && rm latest.tar.gz      # creates the folder "wordpress"
```

Create a database and user as above, open the site's address, and follow WordPress's
setup. Database host: `localhost`.

## Where SQLite and other data files go

Android's shared storage (where `WEBSERVER` is) has **no file locking**. A SQLite
database there works for light use (the demo does it), but with several visitors writing
at once it can corrupt. For anything real, keep it in Termux's home:

```
mkdir -p ~/data
```

and open `/data/data/com.termux/files/home/data/mysite.sqlite` from PHP.

## Backups

`webctl backup` dumps every MariaDB database into the backup file, see
[10. Updates and backups](10-updates-and-backups.md).

Next: [5. Python](05-python.md)
