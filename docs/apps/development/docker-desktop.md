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
- **Solo m4Pro:** en `hosts/macbookPro/homeBrew.nix` el cask está comentado
  (el Intel 2015 no es buen objetivo para la VM).
- **Alternativas más ligeras/declarativas** si algún día se quiere salir del cask:
  `colima` + `docker` CLI (ambos en nixpkgs) u OrbStack.

## Gestión (Nix)

- Declarada en `hosts/m4Pro/homeBrew.nix` (`homebrew.casks`).
- Se instala/actualiza con `darwin-rebuild switch --flake .#m4Pro`.
