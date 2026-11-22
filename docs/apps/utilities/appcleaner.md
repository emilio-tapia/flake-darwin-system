---
name: AppCleaner
source: nix
nixpkg: appcleaner
host: [both]
category: utilities
homepage: https://freemacsoft.net/appcleaner/
price: free
license: propietario (freeware)
tags: [uninstaller, cleanup]
---

# AppCleaner

Desinstalador que elimina una app junto con sus archivos asociados (prefs,
caches, soporte), no solo el `.app`.

## Notas

- **Se instala por Nix**, no por Homebrew: paquete `appcleaner` en
  `darwinModules/desktopApps.nix`. Por eso el cask `appcleaner` está **comentado**
  en `darwinModules/homebrewPackages.nix` (`none`, "installed by Nix") — no es un olvido.

## Gestión (Nix)

- Declarada en `darwinModules/desktopApps.nix` (`environment.systemPackages`),
  gated por `desktopApps.enable`.
