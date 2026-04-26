param(
    [string[]]$Modules = @("app"),
    [Parameter(Mandatory = $true)]
    [string]$Version,
    [switch]$SkipMaven,
    [ValidateSet("timestamp", "release")]
    [string]$ImageNameMode = "timestamp",
    [string]$Platform = "linux/amd64"
)

$ErrorActionPreference = "Stop"

function Resolve-Root {
    return (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
}

function Get-GitValue {
    param([string[]]$GitArgs, [string]$Fallback)
    try {
        $value = & git @GitArgs 2>$null
        if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($value)) {
            return ($value | Select-Object -First 1)
        }
        return $Fallback
    } catch {
        return $Fallback
    }
}

function ConvertTo-Lf {
    param([string]$Content)
    return (($Content -replace "`r`n", "`n") -replace "`r", "`n")
}

function Write-Utf8NoBomFile {
    param([string]$Path, [string]$Content, [switch]$Lf)
    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    if ($Lf) {
        $Content = ConvertTo-Lf -Content $Content
    }
    [System.IO.File]::WriteAllText($Path, $Content, $utf8NoBom)
}

if ($Version -notmatch '^v[0-9]+\.[0-9]+\.[0-9]+$') {
    throw "Version must match vMAJOR.MINOR.PATCH, for example v0.1.0"
}

$root = Resolve-Root
$moduleConfigPath = Join-Path $root "scripts/modules.json"
$moduleConfig = Get-Content $moduleConfigPath -Raw | ConvertFrom-Json
$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$releaseDir = Join-Path $root "release/mini-cicd-mvp-$Version-$timestamp"
New-Item -ItemType Directory -Force -Path $releaseDir | Out-Null

$builtImages = @()

foreach ($moduleName in $Modules) {
    $module = $moduleConfig.modules.$moduleName
    if ($null -eq $module) {
        throw "Unknown module: $moduleName"
    }

    $modulePath = Join-Path $root $module.modulePath
    $jarPath = Join-Path $root $module.jarPath
    $dockerContext = Join-Path $root $module.dockerContext
    $dockerArtifact = Join-Path $dockerContext $module.dockerArtifact
    $timestampImage = "$($module.imageBaseName)-$timestamp`:$Version"
    $releaseImage = "$($module.imageBaseName)-release`:$Version"

    if (-not $SkipMaven) {
        Write-Host "Building Maven module: $moduleName"
        & mvn -f (Join-Path $modulePath "pom.xml") clean package
        if ($LASTEXITCODE -ne 0) {
            throw "Maven build failed for module: $moduleName"
        }
    }

    if (-not (Test-Path $jarPath)) {
        throw "Jar not found: $jarPath"
    }

    Copy-Item -Force $jarPath $dockerArtifact

    Write-Host "Building Docker image: $timestampImage"
    & docker build --platform $Platform -f (Join-Path $dockerContext $module.dockerfile) -t $timestampImage -t $releaseImage $dockerContext
    if ($LASTEXITCODE -ne 0) {
        throw "Docker build failed for module: $moduleName"
    }

    if ($ImageNameMode -eq "release") {
        $runtimeImage = $releaseImage
    } else {
        $runtimeImage = $timestampImage
    }

    $builtImages += [PSCustomObject]@{
        module = $moduleName
        image = $timestampImage
        releaseImage = $releaseImage
        runtimeImage = $runtimeImage
    }
}

$tarName = "images-$Version-$timestamp.tar"
$tarPath = Join-Path $releaseDir $tarName
$imagesToSave = @()
foreach ($img in $builtImages) {
    $imagesToSave += $img.image
    $imagesToSave += $img.releaseImage
}

Write-Host "Saving Docker images to: $tarPath"
& docker save -o $tarPath $imagesToSave
if ($LASTEXITCODE -ne 0) {
    throw "docker save failed"
}

$composeTemplate = Get-Content (Join-Path $root "compose-system/docker-compose.yml") -Raw
$composeContent = $composeTemplate.Replace("mini-cicd-mvp-release:v0.1.0", "mini-cicd-mvp-release:$Version").Replace("APP_VERSION: `"v0.1.0`"", "APP_VERSION: `"$Version`"")
Write-Utf8NoBomFile -Path (Join-Path $releaseDir "docker-compose.yml") -Content $composeContent

$updateScript = @'
#!/bin/bash

set -e

echo "=== start updating mini-cicd-mvp ==="

echo "1. checking Docker..."
docker version >/dev/null

echo "2. checking compose file..."
if [ ! -f ./docker-compose.yml ]; then
    echo "missing required file: ./docker-compose.yml"
    exit 1
fi

if docker compose version >/dev/null 2>&1; then
    COMPOSE_CMD="docker compose"
elif command -v docker-compose >/dev/null 2>&1; then
    COMPOSE_CMD="docker-compose"
else
    echo "missing Docker Compose: install docker compose plugin or docker-compose"
    exit 1
fi

echo "3. loading image bundles..."
FOUND_IMAGE=false
for img_file in *.tar *.tar.gz; do
    if [ -f "$img_file" ]; then
        FOUND_IMAGE=true
        echo "loading image: $img_file"
        docker load -i "$img_file"
    fi
done

if [ "$FOUND_IMAGE" = "false" ]; then
    echo "no image bundle found in current directory"
    exit 1
fi

echo "4. starting docker compose services..."
$COMPOSE_CMD -f docker-compose.yml up -d

echo "=== update complete ==="
$COMPOSE_CMD -f docker-compose.yml ps
echo "health check: http://localhost:8080/health"
echo "version check: http://localhost:8080/version"
'@
Write-Utf8NoBomFile -Path (Join-Path $releaseDir "update.sh") -Content $updateScript -Lf

$deployReadme = @"
# Deploy mini-cicd-mvp

Run this package from a machine with Docker and Docker Compose:

````bash
sh update.sh
curl http://localhost:8080/health
curl http://localhost:8080/version
````

``update.sh`` loads every ``*.tar`` and ``*.tar.gz`` file in this directory before running Docker Compose.
"@
Write-Utf8NoBomFile -Path (Join-Path $releaseDir "README-deploy.md") -Content $deployReadme

$manifest = [PSCustomObject]@{
    name = "mini-cicd-mvp"
    version = $Version
    buildTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    source = [PSCustomObject]@{
        gitCommit = Get-GitValue -GitArgs @("rev-parse", "--short", "HEAD") -Fallback "local-demo"
        gitBranch = Get-GitValue -GitArgs @("rev-parse", "--abbrev-ref", "HEAD") -Fallback "main"
    }
    images = $builtImages
    artifacts = @("docker-compose.yml", $tarName, "update.sh", "README-deploy.md")
    checks = @("GET http://localhost:8080/health", "GET http://localhost:8080/version")
}

Write-Utf8NoBomFile -Path (Join-Path $releaseDir "release-manifest.json") -Content ($manifest | ConvertTo-Json -Depth 5)

Write-Host ""
Write-Host "Build complete"
Write-Host "Release directory: $releaseDir"
Write-Host "Image bundle: $tarPath"
Write-Host "Next step:"
Write-Host "  cd `"$releaseDir`""
Write-Host "  sh update.sh"
