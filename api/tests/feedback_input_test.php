<?php
declare(strict_types=1);

require_once __DIR__ . '/../src/Services/FeedbackInput.php';

use App\Services\FeedbackInput;

function assertSameValue(mixed $expected, mixed $actual, string $message): void
{
    if ($expected !== $actual) {
        throw new RuntimeException($message . ': expected ' . var_export($expected, true) . ', got ' . var_export($actual, true));
    }
}

function assertInvalid(array $input, string $expectedMessage): void
{
    try {
        FeedbackInput::fromArray($input);
    } catch (InvalidArgumentException $exception) {
        assertSameValue($expectedMessage, $exception->getMessage(), 'Validation error mismatch');
        return;
    }

    throw new RuntimeException('Expected invalid feedback input to be rejected.');
}

$normalized = FeedbackInput::fromArray([
    'kategori' => ' saran ',
    'judul' => '  Tambah filter jadwal  ',
    'pesan' => '  Mohon tambahkan filter tanggal untuk jadwal.  ',
]);
assertSameValue('saran', $normalized['kategori'], 'Category should be trimmed');
assertSameValue('Tambah filter jadwal', $normalized['judul'], 'Subject should be trimmed');
assertSameValue('Mohon tambahkan filter tanggal untuk jadwal.', $normalized['pesan'], 'Message should be trimmed');

assertInvalid([
    'kategori' => 'spam',
    'judul' => 'Masukan valid',
    'pesan' => 'Pesan cukup panjang untuk dikirim.',
], 'Kategori masukan tidak valid.');

assertInvalid([
    'kategori' => 'bug',
    'judul' => 'ab',
    'pesan' => 'Pesan cukup panjang untuk dikirim.',
], 'Judul harus berisi 3 sampai 100 karakter.');

assertInvalid([
    'kategori' => 'bug',
    'judul' => 'Jadwal tidak tampil',
    'pesan' => 'Singkat',
], 'Pesan harus berisi 10 sampai 1500 karakter.');

assertSameValue(
    'Tanggapan Admin sudah diterima.',
    FeedbackInput::responseText('  Tanggapan Admin sudah diterima.  '),
    'Admin response should be trimmed',
);

$responseRejected = false;
try {
    FeedbackInput::responseText(str_repeat('x', 1501));
} catch (InvalidArgumentException $exception) {
    assertSameValue('Tanggapan maksimal 1500 karakter.', $exception->getMessage(), 'Response length mismatch');
    $responseRejected = true;
}
if (!$responseRejected) {
    throw new RuntimeException('Admin responses longer than 1500 characters should be rejected.');
}

fwrite(STDOUT, "FeedbackInput tests passed.\n");

