---
name: limpieza
category: flujo — mantenimiento de disco
source: nix
host: m4Pro
declared_in: darwinModules/maintenance.nix
tags: [cache, gc, launchd, disco]
---

# Limpieza de cachés y de generaciones de Nix

Runbook de flujo de `darwinModules/maintenance.nix` (activado con
`maintenance.enable = true;` en `hosts/m4Pro/default.nix`).

## Qué corre solo

| Cuándo | Quién | Qué hace | Log |
|--------|-------|----------|-----|
| Día 1 de cada mes, 11:30 | daemon `org.nixos.maintenance-nix-gc` (root) | Borra generaciones de **sistema** de más de 30 días y recolecta basura del store | `/var/log/maintenance-nix-gc.log` |
| Día 1 de cada mes, 12:00 | agente `org.nixos.maintenance-limpiar` (usuario) | Ejecuta `limpiar --notify`: generaciones de **usuario**, cachés de gestores de paquetes, navegadores y apps | `~/Library/Logs/maintenance-limpiar.log` |

Si el Mac está dormido a esa hora, launchd lo ejecuta al despertar. Si está
apagado, esa pasada se pierde hasta el mes siguiente (o hasta que corras
`limpiar` a mano).

La ventana de rollback (30 días) se cambia con `maintenance.keepDays`.

## Comando manual

```bash
limpiar -n        # simulación: lista lo que borraría, no borra nada
limpiar           # limpia ahora
limpiar --notify  # limpia y manda una notificación con lo liberado
```

`limpiar` no toca las generaciones de sistema (necesitan root). Para eso:

```bash
sudo nix-collect-garbage --delete-older-than 30d
```

Forzar las tareas programadas sin esperar al día 1:

```bash
launchctl kickstart gui/$(id -u)/org.nixos.maintenance-limpiar
sudo launchctl kickstart system/org.nixos.maintenance-nix-gc
```

## Qué borra `limpiar`

| Grupo | Rutas / comando | Se recupera |
|-------|-----------------|-------------|
| Nix (usuario) | `nix-collect-garbage --delete-older-than 30d`, `~/.cache/nix` | No hay rollback a más de 30 días |
| Homebrew | `brew cleanup -s --prune=all` | Se vuelve a descargar al instalar |
| pnpm | `pnpm store prune`, `~/Library/Caches/pnpm` | En el siguiente `pnpm install` |
| npm / uv / pip / node-gyp | `npm cache clean --force`, `uv cache prune`, `~/Library/Caches/{pip,node-gyp}` | En la siguiente instalación |
| Gradle | `~/.gradle/caches/build-cache-*` | El siguiente build es más lento |
| Chrome, Brave | `~/Library/Caches/Google/Chrome*`, `~/Library/Caches/BraveSoftware` | Las páginas cargan más lento la primera vez |
| Thunderbird, VLC | `~/Library/Caches/Thunderbird`, `~/Library/Caches/org.videolan.vlc` | Solo |
| Cursor | actualizador `ShipIt`, `CachedExtensionVSIXs`, `logs`, `Cache`, `CachedData`, `Code Cache`, `GPUCache` | Solo |
| Bruno | `~/Library/Caches/bruno-updater` | Solo |
| Playwright / Puppeteer | builds de más de 90 días en `~/Library/Caches/ms-playwright` y `~/.cache/puppeteer`, conservando el más reciente | `pnpm exec playwright install` / `npx puppeteer browsers install chrome` |

**Una app abierta se omite** (el log dice `omitido: <app> está abierto`), para
no quitarle la caché a un navegador en uso. Ciérrala y repite `limpiar`.

**Nunca se tocan** perfiles, historial, sesiones, contraseñas, ajustes ni
archivos de proyecto: solo carpetas de caché.

## Lo que NO está automatizado (revísalo a mano)

Ocupa mucho, pero no es caché: borrarlo pierde datos o trabajo.

```bash
# Tamaños
du -sh ~/Library/Group\ Containers/group.net.whatsapp.WhatsApp.shared   # medios de WhatsApp
du -sh ~/.android/avd/* ~/Library/Android/sdk/system-images/*           # emuladores Android
du -sh ~/Library/Containers/com.docker.docker                           # disco de Docker
du -sh ~/.claude/jobs ~/.claude/projects                                # historial de Claude Code
du -sh ~/.gradle/caches ~/Library/pnpm/store ~/Downloads ~/.Trash

# Docker (con Docker Desktop abierto): imágenes, contenedores y volúmenes sin uso
docker system df
docker system prune -a --volumes

# Emuladores Android que ya no usas
avdmanager list avd
avdmanager delete avd -n <nombre>

# Caché de dependencias de Gradle completa (se vuelve a descargar todo)
rm -rf ~/.gradle/caches

# Extensiones de Cursor / VS Code si ya migraste a VSCodium
du -sh ~/.cursor/extensions ~/.vscode/extensions

# Ver qué mantiene vivo el store de Nix
nix-store --gc --print-roots | grep -v '^/proc'
nix path-info -Sh /run/current-system
```

WhatsApp: los medios se gestionan desde la app (Ajustes → Almacenamiento y
datos → Administrar almacenamiento).

## Determinate Nix

Determinate recolecta basura del store por su cuenta, pero solo lo que ninguna
generación referencia; por eso este módulo borra antes las generaciones viejas.
El propio Determinate no se actualiza con el flake:

```bash
determinate-nixd version      # versión instalada y última disponible
sudo determinate-nixd upgrade
```
