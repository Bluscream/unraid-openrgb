<?php
/* Included by /update.php before it writes openrgb.cfg: keep only known keys and
 * replace invalid values with the current (or default) setting.
 * $keys holds the current file contents, $default the defaults when #default was sent.
 */
$openrgbDefaults = parse_ini_file("$docroot/plugins/openrgb/default.cfg") ?: [];
$openrgbCurrent = array_merge($openrgbDefaults, $keys);

$openrgbClean = [];
$openrgbClean['SERVICE'] = (($_POST['SERVICE'] ?? '') === 'enable') ? 'enable' : 'disable';
$openrgbClean['I2C'] = (($_POST['I2C'] ?? '') === 'yes') ? 'yes' : 'no';

$openrgbPort = filter_var($_POST['PORT'] ?? '', FILTER_VALIDATE_INT,
    ['options' => ['min_range' => 1024, 'max_range' => 65535]]);
$openrgbClean['PORT'] = ($openrgbPort === false) ? $openrgbCurrent['PORT'] : (string)$openrgbPort;

$openrgbHost = trim($_POST['HOST'] ?? '');
$openrgbClean['HOST'] = filter_var($openrgbHost, FILTER_VALIDATE_IP) ? $openrgbHost : $openrgbCurrent['HOST'];

foreach (array_keys($_POST) as $openrgbKey) {
    if ($openrgbKey[0] !== '#') unset($_POST[$openrgbKey]);
}
$_POST = array_merge($_POST, $openrgbClean);
?>
