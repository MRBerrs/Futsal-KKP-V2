<?php
declare(strict_types=1);

namespace App\Services;

use InvalidArgumentException;

final class FeedbackInput
{
    private const CATEGORIES = ['bug', 'saran', 'keluhan', 'lainnya'];

    /** @return array{kategori: string, judul: string, pesan: string} */
    public static function fromArray(array $input): array
    {
        $category = self::stringValue($input['kategori'] ?? null);
        $subject = self::stringValue($input['judul'] ?? null);
        $message = self::stringValue($input['pesan'] ?? null);

        if (!in_array($category, self::CATEGORIES, true)) {
            throw new InvalidArgumentException('Kategori masukan tidak valid.');
        }
        if (self::length($subject) < 3 || self::length($subject) > 100) {
            throw new InvalidArgumentException('Judul harus berisi 3 sampai 100 karakter.');
        }
        if (self::length($message) < 10 || self::length($message) > 1500) {
            throw new InvalidArgumentException('Pesan harus berisi 10 sampai 1500 karakter.');
        }

        return [
            'kategori' => $category,
            'judul' => $subject,
            'pesan' => $message,
        ];
    }

    public static function responseText(mixed $value): string
    {
        $response = self::stringValue($value);
        if (self::length($response) > 1500) {
            throw new InvalidArgumentException('Tanggapan maksimal 1500 karakter.');
        }
        return $response;
    }

    private static function stringValue(mixed $value): string
    {
        return is_string($value) ? trim($value) : '';
    }

    private static function length(string $value): int
    {
        return function_exists('mb_strlen') ? mb_strlen($value, 'UTF-8') : strlen($value);
    }
}
