<?php
declare(strict_types=1);

namespace App\Core;

final class Environment
{
    public static function value(string $name, string $default): string
    {
        $value = getenv($name);
        return $value === false ? $default : $value;
    }
}
