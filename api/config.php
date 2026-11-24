<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Headers: Content-Type, Authorization, ngrok-skip-browser-warning');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

set_exception_handler(static function (Throwable $exception): never {
    error_log((string)$exception);
    response(false, 'Terjadi kesalahan pada server. Silakan coba lagi.', null, 500);
});

/** @deprecated Use App\Core\Environment::value() in new code. */
function env_value(string $name, string $default): string
{
    return \App\Core\Environment::value($name, $default);
}

/** @deprecated Use App\Core\Database::connection() in new code. */
function db(): PDO
{
    return \App\Core\Database::connection();
}

/** @deprecated Use App\Core\Request::json() in new code. */
function json_input(): array
{
    return \App\Core\Request::json();
}

/** @deprecated Use App\Core\ApiResponse::json() in new code. */
function response(bool $success, string $message, mixed $data = null, int $status = 200): never
{
    \App\Core\ApiResponse::json($success, $message, $data, $status);
}

/** @deprecated Use App\Core\Request::bearerToken() in new code. */
function bearer_token(): ?string
{
    return \App\Core\Request::bearerToken();
}

/** @deprecated Use App\Auth\AuthService::currentUser() in new code. */
function require_user(): array
{
    return \App\Auth\AuthService::currentUser();
}

/** @deprecated Use App\Auth\AuthService::requireRole() in new code. */
function require_role(array $roles): array
{
    return \App\Auth\AuthService::requireRole($roles);
}

/** @deprecated Use App\Services\NotificationService::create() in new code. */
function create_notification(
    int $userId,
    string $title,
    string $message,
    ?int $bookingId = null,
): void {
    \App\Services\NotificationService::create($userId, $title, $message, $bookingId);
}

/** @deprecated Use App\Services\OperationalSettingsService::hours() in new code. */
function operational_hours(): array
{
    return \App\Services\OperationalSettingsService::hours();
}
