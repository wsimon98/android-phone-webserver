<?php
// WEBSERVER/php-demo/html/index.php
// html/ is public. private/ (next to it) is never served; nginx passes its path in
// $_SERVER['SITE_PRIVATE'], so secrets and data files go there.
$private = $_SERVER['SITE_PRIVATE'] ?? __DIR__ . '/../private';

// SQLite needs nothing extra. Android's shared storage has no file locking, so a busy
// SQLite database belongs in Termux's home instead (see docs/04-php-mariadb.md).
$db = new PDO('sqlite:' . $private . '/visits.sqlite');
$db->exec('CREATE TABLE IF NOT EXISTS visits (at TEXT)');
$db->exec("INSERT INTO visits VALUES (datetime('now'))");
$count = $db->query('SELECT COUNT(*) FROM visits')->fetchColumn();
?>
<!doctype html>
<meta charset="utf-8">
<title>PHP demo</title>
<h1>PHP <?= htmlspecialchars(PHP_VERSION) ?> is working</h1>
<p>This page has been loaded <?= (int)$count ?> times.</p>
<?php
// MariaDB example (after you create a database and user, see the guide):
// $pdo = new PDO('mysql:unix_socket=/data/data/com.termux/files/usr/var/run/mysqld.sock;dbname=mysite',
//                'mysite', trim(file_get_contents($private . '/db-password.txt')));
