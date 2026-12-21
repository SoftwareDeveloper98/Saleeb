<#
.SYNOPSIS
    Runs Saleeb.Api locally with ASPNETCORE_ENVIRONMENT=Production on SQL Server.

.DESCRIPTION
    Local production preview (not a deployment configuration):
      * Release build, Production environment: demo seed off unless
        -DemoData is passed, Swagger off unless -Swagger is passed,
        production JWT issuer/audience.
      * Database: SQL Server (provider SqlServer) only. Defaults to the local
        default instance (Server=.) and database OsretSaleeb; pass
        -ServerInstance / -DatabaseName or -ConnectionString for another SQL
        Server. Migrations are applied on startup for this local run.
      * The bootstrap administrator is seeded from Seed__Admin* only when no
        admin exists yet; later runs keep existing accounts and passwords.
      * The demo data set (three families and accounts for all five user
        types, including demo admin ADM-1001) is synchronised on every start
        (-DemoData:$false turns it off): missing seed rows are inserted and,
        with -DemoDataMode Sync (default), existing seed rows are updated to
        the seed files. Passwords changed in the app are kept. All demo accounts
        use -DemoPassword (default Demo12345) and the demo admin ADM-1001
        uses -AdminPassword (default Admin@123). Passwords are reset to these
        values on every start (-ResetPasswords:$false keeps passwords changed
        in the app). Swagger stays off and the
        environment remains Production.
      * State stays outside the repositories under
        %LOCALAPPDATA%\Saleeb\local-production: persistent JWT key and uploads.
      * Plain HTTP on localhost only (Https__Redirect=false). A real deployment
        terminates TLS at the reverse proxy; see docs/Deployment_Guide.md.
      * Media URLs follow the request host unless -PublicBaseUrl is passed, so
        the same API works for Web (localhost) and the Android emulator
        (10.0.2.2, which the emulator maps to this PC's loopback).

.EXAMPLE
    .\scripts\run_local_production.ps1
.EXAMPLE
    .\scripts\run_local_production.ps1 -DemoData:$false
.EXAMPLE
    .\scripts\run_local_production.ps1 -DemoDataMode InsertMissing
.EXAMPLE
    .\scripts\run_local_production.ps1 -ServerInstance '.\SQLEXPRESS' -DatabaseName OsretSaleeb
.EXAMPLE
    .\scripts\run_local_production.ps1 -ConnectionString 'Server=localhost;Database=OsretSaleeb;Trusted_Connection=True;TrustServerCertificate=True'
#>
[CmdletBinding()]
param(
    [ValidateRange(1, 65535)]
    [int]$Port = 5299,
    [string]$WebOrigin = 'http://localhost:8080',
    [string]$ServerInstance = '.',
    [string]$DatabaseName = 'OsretSaleeb',
    [string]$ConnectionString = '',
    [string]$PublicBaseUrl = '',
    [string]$AdminPhone = '01000000000',
    [ValidatePattern('^\d{14}$')]
    [string]$AdminNationalId = '30000000000001',
    [string]$AdminPassword = 'Admin@123',
    [bool]$DemoData = $true,
    [ValidateSet('Sync', 'InsertMissing')]
    [string]$DemoDataMode = 'Sync',
    [string]$DemoPassword = 'Demo12345',
    [bool]$ResetPasswords = $true,
    [switch]$Swagger
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($DemoData -and [string]::IsNullOrWhiteSpace($DemoPassword)) {
    throw '-DemoPassword must not be empty while -DemoData is on.'
}

$backendDir = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$apiDir = Join-Path $backendDir 'src\Saleeb.Api'
$dll = Join-Path $apiDir 'bin\Release\net10.0\Saleeb.Api.dll'

if (-not (Test-Path -LiteralPath $dll)) {
    Write-Host '== Building backend (Release) =='
    Push-Location -LiteralPath $backendDir
    try {
        & dotnet build Saleeb.sln -c Release --nologo
        $buildExit = $LASTEXITCODE
    }
    finally {
        Pop-Location
    }
    if ($buildExit -ne 0) {
        throw "dotnet build failed with exit code $buildExit."
    }
}

$customConnection = -not [string]::IsNullOrWhiteSpace($ConnectionString)
if ($customConnection) {
    $connectionString = $ConnectionString
    $databaseLabel = 'SQL Server (custom -ConnectionString)'
}
else {
    if ($ServerInstance -eq '(localdb)\MSSQLLocalDB') {
        if (-not (Get-Command sqllocaldb -ErrorAction SilentlyContinue)) {
            throw 'SQL Server Express LocalDB was not found (sqllocaldb is not on PATH). Install SQL Server Express LocalDB or pass -ConnectionString for another SQL Server.'
        }
        $instances = @(& sqllocaldb info)
        if ($LASTEXITCODE -ne 0 -or ($instances -notcontains 'MSSQLLocalDB')) {
            & sqllocaldb create MSSQLLocalDB | Out-Null
            if ($LASTEXITCODE -ne 0) {
                throw 'Could not create the SQL Server LocalDB instance MSSQLLocalDB.'
            }
        }
        & sqllocaldb start MSSQLLocalDB | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw 'Could not start the SQL Server LocalDB instance MSSQLLocalDB.'
        }
    }
    $connectionString = "Server=$ServerInstance;Database=$DatabaseName;Trusted_Connection=True;TrustServerCertificate=True;MultipleActiveResultSets=True"
    $databaseLabel = "SQL Server ($ServerInstance, database $DatabaseName)"
}

$stateDir = Join-Path $env:LOCALAPPDATA 'Saleeb\local-production'
$storageDir = Join-Path $stateDir 'storage'
New-Item -ItemType Directory -Force -Path $storageDir | Out-Null

# Reuse one signing key across local restarts so issued tokens survive a restart.
$keyFile = Join-Path $stateDir 'jwt.key'
if (Test-Path -LiteralPath $keyFile) {
    $jwtKey = (Get-Content -LiteralPath $keyFile -Raw).Trim()
}
else {
    $rng = New-Object System.Security.Cryptography.RNGCryptoServiceProvider
    try {
        $keyBytes = New-Object byte[] 48
        $rng.GetBytes($keyBytes)
        $jwtKey = [Convert]::ToBase64String($keyBytes)
    }
    finally {
        $rng.Dispose()
    }
    [System.IO.File]::WriteAllText($keyFile, $jwtKey)
}

$appliedEnv = @(
    'ASPNETCORE_ENVIRONMENT', 'ASPNETCORE_URLS', 'Https__Redirect', 'Jwt__SigningKey',
    'ConnectionStrings__Default', 'Database__Provider', 'Database__ApplyMigrationsOnStartup',
    'Deployment__AllowLocalPreview', 'Deployment__ReplicaCount',
    'Cors__AllowedOrigins__0', 'Storage__Path', 'Storage__PublicBaseUrl',
    'Seed__AdminPhone', 'Seed__AdminNationalId', 'Seed__AdminPassword', 'Seed__AdminName', 'Seed__DemoData', 'Seed__DemoDataMode', 'Seed__DemoPassword', 'Seed__DemoAdminPassword', 'Seed__ResetPasswords', 'Swagger__Enabled'
)
$env:ASPNETCORE_ENVIRONMENT = 'Production'
# Explicit local-only exception; the API production validator blocks localhost endpoints otherwise.
$env:Deployment__AllowLocalPreview = 'true'
$env:Deployment__ReplicaCount = '1'
$env:ASPNETCORE_URLS = "http://127.0.0.1:$Port"
$env:Https__Redirect = 'false'
$env:Jwt__SigningKey = $jwtKey
$env:ConnectionStrings__Default = $connectionString
$env:Database__Provider = 'SqlServer'
$env:Database__ApplyMigrationsOnStartup = 'true'
$env:Cors__AllowedOrigins__0 = $WebOrigin
$env:Storage__Path = $storageDir
$env:Storage__PublicBaseUrl = $PublicBaseUrl
$env:Seed__AdminPhone = $AdminPhone
$env:Seed__AdminNationalId = $AdminNationalId
$env:Seed__AdminPassword = $AdminPassword
$env:Seed__AdminName = 'Administrator'
$env:Seed__DemoData = $(if ($DemoData) { 'true' } else { 'false' })
$env:Seed__DemoDataMode = $DemoDataMode
$env:Seed__DemoPassword = $(if ($DemoData) { $DemoPassword } else { '' })
$env:Seed__DemoAdminPassword = $AdminPassword
$env:Seed__ResetPasswords = $(if ($ResetPasswords) { 'true' } else { 'false' })
$env:Swagger__Enabled = $(if ($Swagger) { 'true' } else { 'false' })

Write-Host ''
Write-Host 'Saleeb API - LOCAL PRODUCTION PREVIEW'
Write-Host "  Environment : Production (demo seed $(if ($DemoData) { "on, $DemoDataMode`: all five user types" } else { 'off; existing rows kept' }))"
Write-Host "  URL         : http://localhost:$Port  (health: /health/ready)"
Write-Host "  Database    : $databaseLabel"
Write-Host "  Storage     : $storageDir"
Write-Host "  Media URLs  : $(if ($PublicBaseUrl) { $PublicBaseUrl } else { 'follow the request host (localhost or 10.0.2.2)' })"
Write-Host "  CORS origin : $WebOrigin"
Write-Host "  Admin login : $AdminNationalId / $AdminPassword (bootstrap admin)"
if ($DemoData) {
    Write-Host "  Demo logins : STU-0001, SVT-1001, SEC-1001, AST-1001 (password: $DemoPassword); ADM-1001 (password: $AdminPassword)"
}
Write-Host "  Swagger     : $(if ($Swagger) { 'enabled' } else { 'disabled (Production default)' })"
Write-Host '  Keep this window open; press Ctrl+C to stop.'
Write-Host ''

Push-Location -LiteralPath $apiDir
try {
    & dotnet $dll
    $exitCode = $LASTEXITCODE
}
finally {
    Pop-Location
    foreach ($name in $appliedEnv) {
        Remove-Item -Path "Env:$name" -ErrorAction SilentlyContinue
    }
}
exit $exitCode
