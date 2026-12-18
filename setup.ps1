# Minecraft Java server setup / update
# Run it through setup.bat (double-click). Put both files in the server folder.
#
# What it does:
#   1. Looks up the newest Minecraft release from Mojang
#   2. Installs the Java version that release needs (via winget), if missing
#   3. Backs up the current world (optional) and keeps the old server.jar
#   4. Downloads the new server.jar from Mojang and verifies it
#   5. Creates start.bat

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $dir

function Say($text) { Write-Host ""; Write-Host "== $text" -ForegroundColor Cyan }

function Get-JavaMajor {
    try {
        $line = (& cmd /c "java -version 2>&1") | Select-Object -First 1
        if ($line -match 'version "(\d+)') { return [int]$Matches[1] }
    } catch { }
    return 0
}

# ---------------------------------------------------------------- 1. newest version
Say "Checking the newest Minecraft version"
$manifest = Invoke-RestMethod 'https://piston-meta.mojang.com/mc/game/version_manifest_v2.json'
$latest   = $manifest.latest.release
$entry    = $manifest.versions | Where-Object { $_.id -eq $latest } | Select-Object -First 1
$meta     = Invoke-RestMethod $entry.url
$jarUrl   = $meta.downloads.server.url
$jarSha1  = $meta.downloads.server.sha1
$needJava = [int]$meta.javaVersion.majorVersion
Write-Host "Newest release: $latest (needs Java $needJava or newer)"

# ---------------------------------------------------------------- 2. Java
Say "Checking Java"
$haveJava = Get-JavaMajor
if ($haveJava -ge $needJava) {
    Write-Host "Java $haveJava is installed. OK."
} else {
    if ($haveJava -eq 0) { Write-Host "Java was not found." } else { Write-Host "Java $haveJava is installed, but it is too old." }
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        Write-Host "Installing Java $needJava (Eclipse Temurin). Windows may ask for permission."
        & winget install --id "EclipseAdoptium.Temurin.$needJava.JDK" -e --accept-source-agreements --accept-package-agreements
        if ($LASTEXITCODE -ne 0) {
            Write-Host "winget could not install Java. Install it by hand from:" -ForegroundColor Yellow
            Write-Host "  https://adoptium.net/temurin/releases/?version=$needJava"
        }
    } else {
        Write-Host "winget is not available on this PC. Install Java $needJava by hand from:" -ForegroundColor Yellow
        Write-Host "  https://adoptium.net/temurin/releases/?version=$needJava"
    }
}

# ---------------------------------------------------------------- 3. server.jar
Say "Checking server.jar"
$jar = Join-Path $dir 'server.jar'
$upToDate = $false
if (Test-Path $jar) {
    $current = (Get-FileHash $jar -Algorithm SHA1).Hash.ToLower()
    if ($current -eq $jarSha1.ToLower()) { $upToDate = $true }
}

if ($upToDate) {
    Write-Host "server.jar is already version $latest. Nothing to download."
} else {
    if (Test-Path $jar) {
        Write-Host "A different server.jar is here already. Updating it to $latest." -ForegroundColor Yellow
        Write-Host "IMPORTANT: stop the server first. A world opened in a newer version cannot go back."
        $answer = Read-Host "Continue with the update? (y/n)"
        if ($answer -notmatch '^[yY]') { Write-Host "Cancelled. Nothing was changed."; exit 0 }

        # optional world backup
        $level = 'world'
        $props = Join-Path $dir 'server.properties'
        if (Test-Path $props) {
            $m = Select-String -Path $props -Pattern '^level-name=(.+)$' | Select-Object -First 1
            if ($m) { $level = $m.Matches[0].Groups[1].Value.Trim() }
        }
        $worldDir = Join-Path $dir $level
        if (Test-Path $worldDir) {
            $answer = Read-Host "Back up the world '$level' to a zip first? Recommended. (y/n)"
            if ($answer -match '^[yY]') {
                $stamp = Get-Date -Format 'yyyy-MM-dd_HHmm'
                $zip = Join-Path $dir "backup_${level}_$stamp.zip"
                Write-Host "Backing up to $zip (this can take a few minutes)..."
                Compress-Archive -Path $worldDir -DestinationPath $zip
                Write-Host "Backup done."
            }
        }

        $stamp = Get-Date -Format 'yyyy-MM-dd_HHmm'
        Rename-Item $jar "server-old_$stamp.jar"
        Write-Host "Old server file kept as server-old_$stamp.jar"
    }

    Write-Host "Downloading Minecraft server $latest from Mojang..."
    $tmp = Join-Path $dir 'server.jar.download'
    Invoke-WebRequest -Uri $jarUrl -OutFile $tmp -UseBasicParsing
    $got = (Get-FileHash $tmp -Algorithm SHA1).Hash.ToLower()
    if ($got -ne $jarSha1.ToLower()) {
        Remove-Item $tmp
        throw "The download is damaged (checksum mismatch). Run setup again."
    }
    Rename-Item $tmp 'server.jar'
    Write-Host "server.jar is now version $latest."
}

# ---------------------------------------------------------------- 4. start.bat
Say "Creating start.bat"
$start = Join-Path $dir 'start.bat'
if (Test-Path $start) {
    Write-Host "start.bat already exists. Left as it is."
} else {
    Set-Content -Path $start -Encoding ASCII -Value @(
        '@echo off',
        'cd /d "%~dp0"',
        'java -Xmx2G -jar server.jar nogui',
        'pause'
    )
    Write-Host "start.bat created."
}

# ---------------------------------------------------------------- 5. EULA note
$eula = Join-Path $dir 'eula.txt'
$eulaOk = (Test-Path $eula) -and ((Get-Content $eula -Raw) -match 'eula\s*=\s*true')

Say "Done"
Write-Host "Start the server by double-clicking start.bat."
if (-not $eulaOk) {
    Write-Host ""
    Write-Host "First start on a new folder: the server stops and creates eula.txt." -ForegroundColor Yellow
    Write-Host "Read https://aka.ms/MinecraftEULA, change eula=false to eula=true in eula.txt,"
    Write-Host "then start it again."
}
if ($haveJava -lt $needJava) {
    Write-Host ""
    Write-Host "Java was just installed: close this window before you run start.bat."
}
Write-Host "Players need Minecraft $latest too (Launcher > Latest Release)."
