<?php
// Router for PHP's built-in web server, replaces the rewrite rules in Grocy's .htaccess:
// existing static files are served as they are, everything else goes to index.php.

$public = __DIR__ . '/app/public';
$path = rawurldecode((string)parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH));
$file = realpath($public . $path);

if ($file !== false
	&& is_file($file)
	&& str_starts_with($file, realpath($public) . '/')
	&& !str_ends_with(strtolower($file), '.php')
	&& !str_starts_with(basename($file), '.'))
{
	return false;
}

// The built-in server puts the requested path here when it contains a dot
$_SERVER['SCRIPT_NAME'] = '/index.php';
$_SERVER['PHP_SELF'] = '/index.php';
$_SERVER['SCRIPT_FILENAME'] = $public . '/index.php';

chdir($public);
require $public . '/index.php';
