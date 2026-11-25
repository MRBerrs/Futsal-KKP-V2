<?php
declare(strict_types=1);

use App\Core\Database;

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

require_once dirname(__DIR__) . '/bootstrap.php';

function readInput(string $label): string
{
    fwrite(STDOUT, $label);
    return trim((string)fgets(STDIN));
}

function readPassword(string $label): string
{
    fwrite(STDOUT, $label);
    return rtrim((string)fgets(STDIN), "\r\n");
}

$username = readInput('Username admin (4-50 karakter): ');
$name = readInput('Nama admin: ');
$email = strtolower(readInput('Email admin: '));
$password = readPassword('Password admin (8-72 byte): ');
$passwordConfirmation = readPassword('Ulangi password admin: ');

if (!preg_match('/^[A-Za-z0-9._-]{4,50}$/D', $username) ||
    strlen($name) < 1 || strlen($name) > 100 ||
    strlen($email) > 120 || !filter_var($email, FILTER_VALIDATE_EMAIL) ||
    strlen($password) < 8 || strlen($password) > 72 ||
    !hash_equals($password, $passwordConfirmation)) {
    fwrite(STDERR, "Data tidak valid. Periksa panjang data, format email, dan kecocokan password.\n");
    exit(1);
}

$pdo = Database::connection();
$identity = $pdo->prepare(
    'SELECT id FROM users
     WHERE username = :username OR LOWER(email) = :email
        OR LOWER(username) = :email_as_username OR LOWER(email) = :username_as_email
     LIMIT 1'
);
$identity->execute([
    'username' => $username,
    'email' => $email,
    'email_as_username' => $email,
    'username_as_email' => strtolower($username),
]);
if ($identity->fetch()) {
    fwrite(STDERR, "Username/email bertabrakan dengan akun yang sudah ada.\n");
    exit(1);
}

$statement = $pdo->prepare(
    "INSERT INTO users (username, password_hash, nama, email, role, aktif)
     VALUES (:username, :password_hash, :nama, :email, 'admin', 1)"
);
$statement->execute([
    'username' => $username,
    'password_hash' => password_hash($password, PASSWORD_DEFAULT),
    'nama' => $name,
    'email' => $email,
]);

fwrite(STDOUT, "Akun Admin berhasil dibuat. Simpan password di password manager.\n");
