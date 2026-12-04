<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

(new \App\Controllers\BookingCancellationController())->handle();
