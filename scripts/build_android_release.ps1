param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^https?://')]
    [string]$ApiBaseUrl,

    [switch]$Clean
)

$ErrorActionPreference = 'Stop'

function Add-TemporaryDrive([string]$Path) {
    $usedLetters = @(Get-PSDrive -PSProvider FileSystem | ForEach-Object Name)
    foreach ($number in (90..68)) {
        $letter = [char]$number
        if ($usedLetters -contains $letter.ToString()) {
            continue
        }

        $drive = "${letter}:"
        & "$env:SystemRoot\System32\subst.exe" $drive $Path
        if ($LASTEXITCODE -ne 0) {
            throw "Gagal membuat alias sementara untuk path: $Path"
        }

        return $drive
    }

    throw 'Tidak ada huruf drive kosong untuk alias sementara. Tutup drive virtual yang tidak dipakai lalu coba lagi.'
}

$flutterLauncher = Get-Command flutter -CommandType Application -ErrorAction Stop |
    ForEach-Object Source |
    Where-Object { $_ -match '[\\/]flutter\.bat$' } |
    Select-Object -First 1
if ([string]::IsNullOrWhiteSpace($flutterLauncher) -or
    -not (Test-Path -LiteralPath $flutterLauncher)) {
    throw 'Flutter SDK tidak ditemukan. Pastikan perintah flutter tersedia di PATH.'
}

$sdkRoot = [System.IO.Path]::GetFullPath(
    (Join-Path (Split-Path $flutterLauncher -Parent) '..')
)
$flutterProject = [System.IO.Path]::GetFullPath(
    (Join-Path $PSScriptRoot '..\flutter_app')
)
if (-not (Test-Path -LiteralPath (Join-Path $flutterProject 'pubspec.yaml'))) {
    throw "Root project Flutter tidak ditemukan: $flutterProject"
}

$apiUrl = $ApiBaseUrl.Trim().TrimEnd('/')
$substExe = Join-Path $env:SystemRoot 'System32\subst.exe'
$mountedDrives = [System.Collections.Generic.List[string]]::new()
$locationPushed = $false
$localPropertiesPath = Join-Path $flutterProject 'android\local.properties'

try {
    $sdkDrive = Add-TemporaryDrive $sdkRoot
    $mountedDrives.Add($sdkDrive)

    Push-Location $flutterProject
    $locationPushed = $true
    $flutterPath = Join-Path $sdkDrive 'bin\flutter.bat'

    if ($Clean) {
        & $flutterPath clean
        if ($LASTEXITCODE -ne 0) {
            throw "flutter clean gagal dengan kode $LASTEXITCODE"
        }
    }

    & $flutterPath pub get
    if ($LASTEXITCODE -ne 0) {
        throw "flutter pub get gagal dengan kode $LASTEXITCODE"
    }

    & $flutterPath build apk --release "--dart-define=API_BASE_URL=$apiUrl"
    if ($LASTEXITCODE -ne 0) {
        throw "Build APK gagal dengan kode $LASTEXITCODE"
    }

    Write-Host "APK berhasil dibuat: $(Join-Path $flutterProject 'build\app\outputs\flutter-apk\app-release.apk')"
}
finally {
    if ($locationPushed) {
        Pop-Location
    }

    # Flutter writes the temporary SDK alias to local.properties. Restore the
    # real SDK path so later Gradle/Android Studio builds keep working.
    if (Test-Path -LiteralPath $localPropertiesPath) {
        $properties = [System.IO.File]::ReadAllText($localPropertiesPath)
        $escapedSdkRoot = $sdkRoot.Replace('\', '\\')
        if ($properties -match '(?m)^flutter\.sdk=') {
            $properties = [regex]::new('(?m)^flutter\.sdk=.*$').Replace(
                $properties,
                "flutter.sdk=$escapedSdkRoot",
                1
            )
        }
        else {
            $properties = $properties.TrimEnd([char[]]"`r`n") + "`r`nflutter.sdk=$escapedSdkRoot`r`n"
        }
        [System.IO.File]::WriteAllText(
            $localPropertiesPath,
            $properties,
            [System.Text.UTF8Encoding]::new($false)
        )
    }

    for ($index = $mountedDrives.Count - 1; $index -ge 0; $index--) {
        & $substExe $mountedDrives[$index] /D
    }
}
