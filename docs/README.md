# Documentación del flake

Índice maestro de la documentación de este `nix-darwin`. Aquí se cataloga el
tooling (CLI, web y apps GUI), se lleva el changelog y se guardan las revisiones
de código.

---

## Secciones

| Sección | Qué contiene | Organización |
|---------|--------------|--------------|
| [runbooks/](runbooks/) | Guías de uso de herramientas **CLI / TUI / terminal** instaladas por Nix (flags, recetas) | Por el archivo `.nix` que declara la tool (`runbooks/<nixfile>/<tool>.md`) |
| [web-tools/](web-tools/) | Catálogo de herramientas **web** (online, sin instalar) | Por propósito (`<dominio>/<categoría>/<tool>.md`); facetas como tags |
| [apps/](apps/) | Catálogo de **apps GUI** (Homebrew cask / MAS / Nix) | Por propósito (`<categoría>/<app>.md`); fuente como tag |
| [changelog/](changelog/) | Entradas detalladas por versión (`vX.Y.Z.md`) | Semver; ver también [`CHANGELOG.md`](../CHANGELOG.md) en la raíz |
| [code-review.md](code-review.md) · [code-review_22032026.md](code-review_22032026.md) | Revisiones de código del repo | Por fecha |

---

## ¿Dónde documento cada cosa?

```
¿La herramienta…                                    → va en
─────────────────────────────────────────────────────────────
se instala por Nix y se usa en terminal (CLI/TUI)?  → runbooks/
es una web (no se instala, solo navegador)?         → web-tools/
es una app GUI (cask / Mac App Store / nixpkgs)?    → apps/
```

- **CLI/TUI** (p. ej. `dirsearch`, `ast-grep`) → [runbooks/](runbooks/), en la
  subcarpeta del `.nix` donde está declarada.
- **Web** (p. ej. astexplorer.net, zperiod) → [web-tools/](web-tools/), por
  dominio/categoría.
- **App GUI** (p. ej. Handy, Figma, VLC) → [apps/](apps/), por categoría, con
  `source: homebrew-cask | mas | nix` en el frontmatter.

---

## Regla de taxonomía (común a web-tools y apps)

**Las carpetas son por propósito; las facetas van como tags en el frontmatter,
no como carpetas.** Faceta = `source`, `host`, `languages`, `type`, `price`.

> Motivo: un mismo propósito vive en varias fuentes/lenguajes (reproductor de
> vídeo: IINA es cask, VLC es nix; explorador de AST: uno es solo Python, otro
> multi-lenguaje). Si la fuente o el lenguaje fueran carpeta, ese propósito
> quedaría partido en varios árboles.

`runbooks/` es la excepción: **sí** se agrupa por fuente (el `.nix` que la
declara), porque un runbook de CLI está atado al módulo que lo instala.

Cada carpeta tiene su propio `README.md` con la tabla índice de su contenido.

---

## Atajos

- `webtool` (zsh, ambos hosts): lista las herramientas de [web-tools/](web-tools/)
  vía fzf (leyendo `name:`/`url:` del frontmatter) y abre la elegida en el
  navegador. Definido en `home_manager/*.nix` (`programs.zsh.initContent`).

## Convenciones de changelog

- Resumen acumulativo (Keep a Changelog): [`CHANGELOG.md`](../CHANGELOG.md) en la raíz.
- Entrada detallada por versión: `docs/changelog/vX.Y.Z.md`.
- Versión actual en el archivo [`VERSION`](../VERSION).
