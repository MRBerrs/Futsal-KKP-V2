<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';
require_once __DIR__ . '/src/Controllers/ReportDetailController.php';

(new \App\Controllers\ReportDetailController())->handle();