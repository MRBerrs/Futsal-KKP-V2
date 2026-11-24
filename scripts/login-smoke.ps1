$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($env:FUTSAL_API_URL)) {
    throw 'Set FUTSAL_API_URL, for example http://localhost/futsal/api/login.php.'
}
if ([string]::IsNullOrWhiteSpace($env:FUTSAL_TEST_USERNAME)) {
    throw 'Set FUTSAL_TEST_USERNAME to a non-production test account.'
}

$securePassword = Read-Host 'Test account password' -AsSecureString
$passwordPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
try {
    $password = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($passwordPointer)
    $body = @{
        username = $env:FUTSAL_TEST_USERNAME
        password = $password
    } | ConvertTo-Json

    $response = Invoke-RestMethod `
        -Uri $env:FUTSAL_API_URL `
        -Method Post `
        -ContentType 'application/json' `
        -Body $body

    [PSCustomObject]@{
        Success = $response.success
        Message = $response.message
        Username = $response.data.username
        Role = $response.data.role
    }
}
finally {
    $password = $null
    $body = $null
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($passwordPointer)
}
