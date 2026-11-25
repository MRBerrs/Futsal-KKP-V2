<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

header('Cache-Control: no-store, no-cache, must-revalidate, max-age=0');

if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'GET') {
    \App\Core\ApiResponse::json(false, 'Method tidak diizinkan.', null, 405);
}

// Perbarui metadata ini setiap kali merilis build baru.
\App\Core\ApiResponse::json(true, 'Informasi versi aplikasi.', [
    'latest_version' => '1.7.0',
    'latest_build' => 6,
    'changelog' => [
        'Form Kritik & Saran untuk laporan bug, keluhan, dan ide pengguna.',
        'Admin dapat membaca masukan dan mengirim tanggapan.',
        'Pengguna dapat melihat status tindak lanjut serta balasan Admin.',
    ],
    // Isi dengan URL HTTPS file APK/AAB saat rilis baru tersedia.
    'download_url' => '',
]);
