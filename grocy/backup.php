<?php
// Consistent copy of a live SQLite database: php backup.php <source> <destination>
// Written to a temporary name first, so an interrupted run never looks like a backup.

[, $source, $destination] = $argv;
$temporary = $destination . '.tmp';
@unlink($temporary);

$db = new PDO('sqlite:' . $source, null, null, [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$db->exec('PRAGMA busy_timeout = 30000');
$db->exec('VACUUM INTO ' . $db->quote($temporary));

$check = (new PDO('sqlite:' . $temporary))->query('PRAGMA integrity_check')->fetchColumn();
if ($check !== 'ok')
{
	fwrite(STDERR, "Backup integrity check failed: $check\n");
	exit(1);
}
rename($temporary, $destination);
