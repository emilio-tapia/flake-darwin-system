---
name: DBeaver
source: nix
nixpkg: dbeaver-bin
host: [both]
category: development
homepage: https://dbeaver.io/
price: free
license: open-source
tags: [database, sql, gui]
---

# DBeaver

Cliente de base de datos universal (PostgreSQL, MySQL, SQLite, etc.).

## Notas

- **Se instala por Nix**, no por Homebrew: paquete `dbeaver-bin` en
  `darwinModules/desktopApps.nix` (`-bin` = binario precompilado, evita compilar).
- Por eso en los `homeBrew.nix` los casks relacionados están **comentados**:
  `dbeaver-community` ("installed by nix") y `dbvisualizer` ("app runtime error in
  intel"). Si vieras esos comentarios, es a propósito — la app viene de Nix.

## Gestión (Nix)

- Declarada en `darwinModules/desktopApps.nix` (`environment.systemPackages`),
  gated por `desktopApps.enable`.
- Declarativa pura; se actualiza con el resto de nixpkgs (`nix flake update`).
