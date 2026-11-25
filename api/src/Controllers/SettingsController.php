<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;
final class SettingsController
{
    public function handle(): void
    {
        $user = AuthService::currentUser();
        $method = $_SERVER['REQUEST_METHOD'];

        if ($method === 'GET') {
            $statement = Database::connection()->query(
                'SELECT nama_usaha, alamat, jam_buka, jam_tutup,
                        aturan_pembatalan, minimal_dp, info_pembayaran
                 FROM operational_settings WHERE id = 1 LIMIT 1'
            );
            $settings = $statement->fetch();
            if (!$settings) {
                ApiResponse::json(false, 'Pengaturan operasional belum tersedia', null, 404);
            }
            ApiResponse::json(true, 'Pengaturan operasional berhasil dimuat', $settings);
        }

        if ($method === 'PUT') {
            AuthService::requireRole(['admin']);
            $input = Request::json();
            $nameInput = $input['nama_usaha'] ?? '';
            $addressInput = $input['alamat'] ?? '';
            $cancellationInput = $input['aturan_pembatalan'] ?? '';
            if (!is_string($nameInput) || !is_string($addressInput) ||
                !is_string($cancellationInput)) {
                ApiResponse::json(false, 'Data pengaturan tidak valid', null, 422);
            }
            $name = trim($nameInput);
            $address = trim($addressInput);
            $openInput = $input['jam_buka'] ?? null;
            $closeInput = $input['jam_tutup'] ?? null;
            $validTimeTypes = ($openInput === null || is_string($openInput)) &&
                ($closeInput === null || is_string($closeInput));
            $openTime = is_string($openInput) ? trim($openInput) : '';
            $closeTime = is_string($closeInput) ? trim($closeInput) : '';
            $allDay = $openTime === '' && $closeTime === '';
            $cancellationPolicy = trim($cancellationInput);
            $paymentInfoInput = $input['info_pembayaran'] ?? null;
            if ($paymentInfoInput !== null && !is_string($paymentInfoInput)) {
                ApiResponse::json(false, 'Informasi pembayaran tidak valid', null, 422);
            }
            $paymentInfo = is_string($paymentInfoInput) ? trim($paymentInfoInput) : '';
            $minimumDp = filter_var($input['minimal_dp'] ?? null, FILTER_VALIDATE_FLOAT);
            $validTime = static fn(string $value): bool => (bool)preg_match(
                '/^(?:[01]\d|2[0-3]):[0-5]\d(?::[0-5]\d)?$/',
                $value,
            );

            if ($name === '' || strlen($name) > 150 || strlen($address) > 5000 ||
                strlen($cancellationPolicy) > 5000 || strlen($paymentInfo) > 5000 ||
                !$validTimeTypes ||
                (!$allDay && (!$validTime($openTime) || !$validTime($closeTime))) ||
                $minimumDp === false || $minimumDp < 0 || $minimumDp > 100) {
                ApiResponse::json(false, 'Nama, jam operasional, atau persentase DP tidak valid', null, 422);
            }

            $statement = Database::connection()->prepare(
                'INSERT INTO operational_settings
                 (id, nama_usaha, alamat, jam_buka, jam_tutup, aturan_pembatalan, minimal_dp, info_pembayaran)
                 VALUES (1, :nama, :alamat, :buka, :tutup, :aturan, :dp, :info_pembayaran)
                 ON DUPLICATE KEY UPDATE
                   nama_usaha = VALUES(nama_usaha), alamat = VALUES(alamat),
                   jam_buka = VALUES(jam_buka), jam_tutup = VALUES(jam_tutup),
                   aturan_pembatalan = VALUES(aturan_pembatalan), minimal_dp = VALUES(minimal_dp),
                   info_pembayaran = VALUES(info_pembayaran)'
            );
            $statement->execute([
                'nama' => $name,
                'alamat' => $address === '' ? null : $address,
                'buka' => $allDay ? null : (strlen($openTime) === 5 ? $openTime . ':00' : $openTime),
                'tutup' => $allDay ? null : (strlen($closeTime) === 5 ? $closeTime . ':00' : $closeTime),
                'aturan' => $cancellationPolicy === '' ? null : $cancellationPolicy,
                'dp' => $minimumDp,
                'info_pembayaran' => $paymentInfo === '' ? null : $paymentInfo,
            ]);
            ApiResponse::json(true, 'Pengaturan operasional berhasil disimpan');
        }

        ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
    }
}
