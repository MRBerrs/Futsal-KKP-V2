<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

header('Cache-Control: no-store, no-cache, must-revalidate, max-age=0');

if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'GET') {
    \App\Core\ApiResponse::json(false, 'Method tidak diizinkan.', null, 405);
}

// Perbarui metadata ini setiap kali merilis build baru.
\App\Core\ApiResponse::json(true, 'Informasi versi aplikasi.', [
    'latest_version' => '1.0.1',
    'latest_build' => 2,
    'changelog' => [
        'Nama dan ikon aplikasi diperbarui menjadi jR Futsal.',
        'Aplikasi menampilkan catatan perubahan setelah diperbarui.',
        'Pengecekan versi terbaru dan informasi build ditambahkan.',
    ],
    // Isi dengan URL HTTPS file APK/AAB saat rilis baru tersedia.
    'download_url' => '',
]);
