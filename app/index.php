<?php
// Home page. It waits RESPONSE_DELAY seconds (file baked into the image by the
// Dockerfile from the repository root) before responding, so a delay pushed
// through the CI/CD pipeline shows up in the monitoring.
$delayFile = '/var/www/RESPONSE_DELAY';
$delay = is_readable($delayFile) ? (float) trim(file_get_contents($delayFile)) : 0;
if ($delay > 0) {
    usleep((int) round(min($delay, 30) * 1000000));
}

require_once __DIR__ . '/config.php';

redirect(current_user() ? 'dashboard.php' : 'login.php');
