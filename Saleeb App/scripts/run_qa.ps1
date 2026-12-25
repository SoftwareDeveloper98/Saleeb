<#
.SYNOPSIS
    Runs the Saleeb App + Saleeb Backend quality gates.

.DESCRIPTION
    Offline gates (default):
      * Backend: dotnet build + dotnet test (Release, SQLite).
      * Flutter: pub get, analyze lib (infos fatal), full offline test suite.

    With -Live the script also starts the Release API on a throw-away SQLite
    database (fresh JWT key, demo seed, raised rate limits), runs the real-HTTP
    live test suite twice against it for idempotency, then stops the API and
    deletes the temporary database and logs.

    The script expects this layout:
      <workspace>\Saleeb App\scripts\run_qa.ps1
      <workspace>\Saleeb Backend\Saleeb.sln

.EXAMPLE
    scripts\run_qa.ps1
.EXAMPLE
    scripts\run_qa.ps1 -Live
.EXAMPLE
    scripts\run_qa.ps1 -Live -Port 5399 -SkipPubGet
#>
[CmdletBinding()]
param(
    [switch]$Live,
    [switch]$SkipBackend,
    [switch]$SkipFlutter,
    [switch]$SkipPubGet,
    [ValidateRange(1, 65535)]
    [int]$Port = 5299
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($SkipBackend -and $SkipFlutter -and -not $Live) {
    throw 'Nothing to do: -SkipBackend and -SkipFlutter were both set without -Live.'
}

$appDir = (Resolve-Path -LiteralPath (Split-Path -Parent $PSScriptRoot)).Path
$backendDir = (Resolve-Path -LiteralPath (Join-Path (Split-Path -Parent $appDir) 'Saleeb Backend')).Path
$apiProjectDir = Join-Path $backendDir 'src\Saleeb.Api'
$apiDll = Join-Path $apiProjectDir 'bin\Release\net10.0\Saleeb.Api.dll'

function Invoke-Native {
    param(
        [Parameter(Mandatory = $true)][string]$Title,
        [Parameter(Mandatory = $true)][string]$WorkingDirectory,
        [Parameter(Mandatory = $true)][string]$FilePath,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )

    Write-Host ''
    Write-Host "== $Title =="
    Push-Location -LiteralPath $WorkingDirectory
    try {
        & $FilePath @Arguments
        $exitCode = $LASTEXITCODE
    }
    finally {
        Pop-Location
    }
    if ($exitCode -ne 0) {
        throw "'$Title' failed with exit code $exitCode."
    }
}

function Show-LogTail {
    param([string]$Path, [int]$Lines = 40)
    if (Test-Path -LiteralPath $Path) {
        $tail = Get-Content -LiteralPath $Path -Tail $Lines -ErrorAction SilentlyContinue
        if ($tail) {
            Write-Host "--- $Path (last $Lines lines) ---"
            $tail | ForEach-Object { Write-Host $_ }
        }
    }
}

# ---------------------------------------------------------------- backend gates

if (-not $SkipBackend) {
    Invoke-Native -Title 'Backend: build (Release)' -WorkingDirectory $backendDir `
        -FilePath 'dotnet' -Arguments @('build', 'Saleeb.sln', '-c', 'Release', '--nologo')
    Invoke-Native -Title 'Backend: tests (Release, SQLite)' -WorkingDirectory $backendDir `
        -FilePath 'dotnet' -Arguments @('test', 'Saleeb.sln', '-c', 'Release', '--no-build', '--nologo')
}

# ---------------------------------------------------------------- flutter gates

if (-not $SkipFlutter) {
    if (-not $SkipPubGet) {
        Invoke-Native -Title 'Flutter: pub get' -WorkingDirectory $appDir `
            -FilePath 'flutter' -Arguments @('pub', 'get')
    }
    Invoke-Native -Title 'Flutter: analyze lib' -WorkingDirectory $appDir `
        -FilePath 'flutter' -Arguments @('analyze', '--no-pub', 'lib')
    Invoke-Native -Title 'Flutter: offline tests' -WorkingDirectory $appDir `
        -FilePath 'flutter' -Arguments @('test', '--no-pub', '--reporter', 'compact')
}

# ------------------------------------------------------------- live HTTP suite

if ($Live) {
    if (-not (Test-Path -LiteralPath $apiDll)) {
        throw "Release API binary not found: $apiDll. Run without -SkipBackend first."
    }

    # Fail fast when another process already owns the port.
    $listener = $null
    try {
        $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, $Port)
        $listener.Start()
    }
    catch {
        throw "Port $Port is already in use. Pick another port with -Port."
    }
    finally {
        if ($listener) { $listener.Stop() }
    }

    $tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('saleeb_qa_' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null
    $dbPath = Join-Path $tempRoot 'qa.db'
    $outLog = Join-Path $tempRoot 'api_out.log'
    $errLog = Join-Path $tempRoot 'api_err.log'

    $rng = New-Object System.Security.Cryptography.RNGCryptoServiceProvider
    try {
        $keyBytes = New-Object byte[] 48
        $rng.GetBytes($keyBytes)
        $jwtKey = [Convert]::ToBase64String($keyBytes)
    }
    finally {
        $rng.Dispose()
    }

    $qaEnv = @{
        'ASPNETCORE_ENVIRONMENT'               = 'Development'
        'ASPNETCORE_URLS'                      = "http://127.0.0.1:$Port"
        'Database__Provider'                   = 'Sqlite'
        'Database__ApplyMigrationsOnStartup'   = 'true'
        'ConnectionStrings__Default'           = "Data Source=$dbPath"
        'Seed__AdminPhone'                     = '01000000000'
        'Seed__AdminNationalId'                = '30000000000001'
        'Seed__AdminPassword'                  = 'ChangeMe123'
        'Seed__DemoData'                       = 'true'
        'Seed__DemoPassword'                   = 'Demo12345'
        'RateLimit__AuthPerMinute'             = '1000'
        'RateLimit__WritePerMinute'            = '10000'
        'Jwt__SigningKey'                      = $jwtKey
    }

    $apiProcess = $null
    try {
        foreach ($name in $qaEnv.Keys) {
            Set-Item -Path "Env:$name" -Value $qaEnv[$name]
        }

        Write-Host ''
        Write-Host "== Live API: start on 127.0.0.1:$Port (temp SQLite) =="
        $apiProcess = Start-Process -FilePath 'dotnet' -ArgumentList ('"' + $apiDll + '"') `
            -WorkingDirectory $apiProjectDir -RedirectStandardOutput $outLog -RedirectStandardError $errLog `
            -WindowStyle Hidden -PassThru

        $deadline = (Get-Date).AddSeconds(120)
        $ready = $false
        while ((Get-Date) -lt $deadline) {
            if ($apiProcess.HasExited) {
                Show-LogTail -Path $outLog
                Show-LogTail -Path $errLog
                throw "API process exited during startup (exit code $($apiProcess.ExitCode))."
            }
            try {
                $response = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/health/ready" `
                    -UseBasicParsing -TimeoutSec 2
                if ($response.StatusCode -eq 200) {
                    $ready = $true
                    break
                }
            }
            catch {
                # Not ready yet (still migrating or binding).
            }
            Start-Sleep -Milliseconds 500
        }
        if (-not $ready) {
            Show-LogTail -Path $outLog
            Show-LogTail -Path $errLog
            throw 'API did not become ready within 120 seconds.'
        }

        $liveFiles = @(Get-ChildItem -LiteralPath (Join-Path $appDir 'test') -Recurse -File -Filter '*live*_test.dart' |
            Sort-Object FullName |
            ForEach-Object { $_.FullName.Substring($appDir.Length + 1).Replace('\', '/') })
        if ($liveFiles.Count -eq 0) {
            throw 'No live test files were found under test/.'
        }
        Write-Host "Live test files: $($liveFiles.Count)"

        $baseUrl = "http://127.0.0.1:$Port/api/v1/"
        for ($run = 1; $run -le 2; $run++) {
            $liveArgs = @('test', '--no-pub', '--reporter', 'compact', '-j', '1') + $liveFiles + @(
                "--dart-define=API_BASE_URL=$baseUrl",
                '--dart-define=LIVE_USER=32000000000001',
                '--dart-define=LIVE_USER2=32000000000010',
                '--dart-define=LIVE_STAFF=32000000000013',
                '--dart-define=LIVE_ADMIN=30000000000001',
                '--dart-define=LIVE_PASSWORD=Demo12345',
                '--dart-define=LIVE_ADMIN_PASSWORD=ChangeMe123'
            )
            Invoke-Native -Title "Flutter: live HTTP suite (run $run/2)" -WorkingDirectory $appDir `
                -FilePath 'flutter' -Arguments $liveArgs
        }
    }
    finally {
        if ($apiProcess -and -not $apiProcess.HasExited) {
            Stop-Process -Id $apiProcess.Id -Force -ErrorAction SilentlyContinue
            try { Wait-Process -Id $apiProcess.Id -Timeout 10 -ErrorAction SilentlyContinue } catch { }
        }
        foreach ($name in $qaEnv.Keys) {
            Remove-Item -Path "Env:$name" -ErrorAction SilentlyContinue
        }
        for ($attempt = 1; $attempt -le 5; $attempt++) {
            if (-not (Test-Path -LiteralPath $tempRoot)) { break }
            try {
                Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction Stop
            }
            catch {
                Start-Sleep -Milliseconds 500
            }
        }
        if (Test-Path -LiteralPath $tempRoot) {
            Write-Warning "Temporary QA folder was left behind: $tempRoot"
        }
    }
}

Write-Host ''
Write-Host '== QA Summary =='
Write-Host 'All requested QA checks passed.'
