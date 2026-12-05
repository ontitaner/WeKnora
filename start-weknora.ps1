# @AI_GENERATED: One-click local WeKnora startup
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repositoryRoot = [System.IO.Path]::GetFullPath($PSScriptRoot)
$envFile = Join-Path $repositoryRoot '.env'
$docreaderImage = 'wechatopenai/weknora-docreader:latest'
$previousWeKnoraVersion = [Environment]::GetEnvironmentVariable('WEKNORA_VERSION', 'Process')

function Invoke-DockerCommand {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments
    )

    & $script:dockerPath @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Docker command failed (exit code $LASTEXITCODE): docker $($Arguments -join ' ')"
    }
}

try {
    if (-not (Test-Path -LiteralPath $envFile -PathType Leaf)) {
        throw "Required .env file was not found at '$envFile'. Restore or create the deployment .env file, then run this script again. The script does not create or modify .env."
    }

    $dockerCommand = Get-Command docker.exe -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if (-not $dockerCommand) {
        $dockerCommand = Get-Command docker -CommandType Application -ErrorAction SilentlyContinue |
            Select-Object -First 1
    }

    $dockerCandidates = @()
    if ($dockerCommand) {
        $dockerCandidates += $dockerCommand.Source
    }
    if ($env:LOCALAPPDATA) {
        $dockerCandidates += Join-Path $env:LOCALAPPDATA 'Programs\Docker\Docker\resources\bin\docker.exe'
        $dockerCandidates += Join-Path $env:LOCALAPPDATA 'Docker\Docker\resources\bin\docker.exe'
    }
    if ($env:ProgramFiles) {
        $dockerCandidates += Join-Path $env:ProgramFiles 'Docker\Docker\resources\bin\docker.exe'
    }

    $script:dockerPath = $dockerCandidates |
        Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) } |
        Select-Object -First 1
    if (-not $script:dockerPath) {
        throw 'Docker CLI was not found on PATH or in the standard Docker Desktop installation folders. Install Docker Desktop or add docker.exe to PATH, then try again.'
    }

    & $script:dockerPath info *> $null
    if ($LASTEXITCODE -ne 0) {
        throw 'Docker Engine is unavailable. Start Docker Desktop and wait until its engine is running, then run this script again.'
    }

    & $script:dockerPath compose version *> $null
    if ($LASTEXITCODE -ne 0) {
        throw 'Docker Compose v2 is unavailable. Update Docker Desktop or install the Docker Compose plugin, then run this script again.'
    }

    # Ensure Compose resolves the required local docreader:latest tag. This matches
    # this deployment's .env setting without reading or printing any .env values.
    $env:WEKNORA_VERSION = 'latest'
    Push-Location -LiteralPath $repositoryRoot
    try {
        & $script:dockerPath image inspect $docreaderImage *> $null
        if ($LASTEXITCODE -ne 0) {
            Write-Host "Local image '$docreaderImage' is missing. Building only the docreader service..." -ForegroundColor Yellow
            Invoke-DockerCommand -Arguments @('compose', 'build', 'docreader')

            & $script:dockerPath image inspect $docreaderImage *> $null
            if ($LASTEXITCODE -ne 0) {
                throw "The docreader build completed without producing '$docreaderImage'. Check the build output and docker/Dockerfile.docreader."
            }
        }
        else {
            Write-Host "Using existing local image '$docreaderImage'; skipping the docreader build."
        }

        Write-Host 'Starting WeKnora without pulling images...'
        Invoke-DockerCommand -Arguments @('compose', 'up', '-d', '--pull', 'never')

        Write-Host ''
        Write-Host 'WeKnora service status:' -ForegroundColor Cyan
        Invoke-DockerCommand -Arguments @('compose', 'ps')
        Write-Host ''
        Write-Host 'Frontend: http://localhost:8081' -ForegroundColor Green
    }
    finally {
        Pop-Location
    }
}
catch {
    Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
finally {
    [Environment]::SetEnvironmentVariable('WEKNORA_VERSION', $previousWeKnoraVersion, 'Process')
}
# @AI_GENERATED: end
