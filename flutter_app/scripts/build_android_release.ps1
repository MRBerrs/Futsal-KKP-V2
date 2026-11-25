param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^https?://')]
    [string]$ApiBaseUrl,

    [switch]$Clean
)

$ErrorActionPreference = 'Stop'
$rootScript = Join-Path $PSScriptRoot '..\..\scripts\build_android_release.ps1'
if (-not (Test-Path -LiteralPath $rootScript)) {
    throw "Script build utama tidak ditemukan: $rootScript"
}

$arguments = @{ ApiBaseUrl = $ApiBaseUrl }
if ($Clean) {
    $arguments.Clean = $true
}

& $rootScript @arguments
