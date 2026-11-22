---
name: Docker Desktop
source: homebrew-cask
cask: docker-desktop
host: [m4Pro]
category: development
homepage: https://www.docker.com/products/docker-desktop/
price: freemium
license: propietario
tags: [containers, docker, virtualization]
---

# Docker Desktop

Entorno de contenedores Docker con su VM y GUI para macOS.

## Notas

- **Nombre del cask:** es `docker-desktop`, no `docker` (Homebrew renombró el cask;
  `docker` a secas ahora es solo el CLI).
- **Licencia:** gratis para uso personal, educación y empresas pequeñas; de pago
  para empresas grandes. Por eso `price: freemium`.
- **Solo m4Pro:** en `darwinModules/homebrewPackages.nix` el cask es `onlyM4` (además exige macOS 14+)
  (el Intel 2015 no es buen objetivo para la VM).
- **Alternativas más ligeras/declarativas** si algún día se quiere salir del cask:
  `colima` + `docker` CLI (ambos en nixpkgs) u OrbStack.

## Gestión (Nix)

- Declarada en `darwinModules/homebrewPackages.nix` (`"docker-desktop" = onlyM4;`).
- Si el switch dice `The cask 'docker-desktop' cannot be upgraded as-is`, ejecuta una vez
  `brew reinstall --cask --force docker-desktop` (pide contraseña; conserva imágenes y contenedores).
- Se instala/actualiza con `darwin-rebuild switch --flake .#m4Pro`.
