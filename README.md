# Minecraft server setup (Windows)

One-click setup and update for a Minecraft: Java Edition server on Windows.

## Download

**[Download ZIP](https://github.com/Burnsey23/minecraft-server-setup/archive/refs/heads/main.zip)**

## How to use

1. Download the ZIP and extract it.
2. Copy `setup.bat` and `setup.ps1` into your server folder (the one with `server.jar`), or into an empty folder for a new server.
3. Double-click `setup.bat`.
4. When it finishes, double-click `start.bat` to start the server.

## What it does

- Looks up the newest Minecraft release from Mojang.
- Installs the Java version that release needs (Eclipse Temurin, through winget) if it is missing or too old.
- Asks before updating an existing server, offers to zip the world as a backup, and keeps the old `server.jar` under a new name.
- Downloads the new `server.jar` directly from Mojang and verifies its checksum.
- Creates `start.bat` if there is none.

## Notes

- Stop the server before updating. A world opened in a newer version cannot go back to the older one.
- On a brand-new folder the first start stops and creates `eula.txt`. Read the [Minecraft EULA](https://aka.ms/MinecraftEULA), change `eula=false` to `eula=true`, and start again.
- Players need the same Minecraft version as the server (Launcher > Latest Release).
- This repository contains no Mojang files and no worlds. Move worlds between PCs separately.
