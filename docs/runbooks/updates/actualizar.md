---
name: actualizar
category: flujo — actualizaciones mensuales
source: nix
host: m4Pro
declared_in: darwinModules/updates.nix
tags: [update, flake.lock, launchd, darwin-rebuild]
---

# Actualizaciones mensuales

Runbook de flujo de `darwinModules/updates.nix` (activado con
`updates.enable = true;` en `hosts/m4Pro/default.nix`).

La actualización se **prepara sola** y se **aplica a mano**: el switch también
corre Homebrew con `upgrade` y `cleanup = "zap"`, y eso no debe pasar sin
supervisión mientras hay apps abiertas.

## Qué corre solo

| Cuándo | Quién | Qué hace | Log |
|--------|-------|----------|-----|
| Día 1 de cada mes, 13:00 | agente `org.nixos.updates-preparar` (usuario) | `actualizar --preparar`: `nix flake update`, compila el sistema nuevo y notifica cuántos paquetes cambian | `~/Library/Logs/updates-actualizar.log` |
| Día 1 de cada mes, 06:00 UTC | GitHub Actions (`.github/workflows/update-flake-lock.yml`) | Abre un PR con `flake.lock` actualizado | pestaña Actions del repo |

Si la compilación falla, `flake.lock` se restaura y no cambia nada; llega una
notificación con el error.

## Aplicar

```bash
actualizar
```

Muestra el diff de versiones (`nvd`), pide sudo (Touch ID) y hace
`darwin-rebuild switch`. Si ya había una actualización preparada, aplica esa
misma (no vuelve a mover los inputs); si no, actualiza y compila primero.

Después, cuando confirmes que todo va bien:

```bash
git add flake.lock && git commit -m "chore(flake): update flake.lock"
```

## Otros comandos

```bash
actualizar --preparar                                   # preparar sin aplicar
cat ~/.local/state/nix-darwin-update/diff.txt           # último diff preparado
git checkout -- flake.lock                              # descartar la actualización preparada
sudo darwin-rebuild switch --rollback                   # volver a la generación anterior
launchctl kickstart gui/$(id -u)/org.nixos.updates-preparar   # forzar la tarea mensual
```

## Qué NO actualiza

- **Determinate Nix**: el daemon no viene del flake. El agente avisa si hay
  versión nueva; se actualiza con `sudo determinate-nixd upgrade`.
- **macbookPro**: sus inputs `*-legacy` están fijados a commits exactos de
  25.05; `nix flake update` no los mueve.
- **Casks con auto-actualización** (Chrome, Cursor, Zoom…): Homebrew los deja
  a su propio actualizador.

## El PR de GitHub y el agente local

Hacen lo mismo por dos caminos. Si haces merge del PR, trae el lock con
`git pull` antes de `actualizar`; si el agente local ya dejó un `flake.lock`
modificado, descártalo primero (`git checkout -- flake.lock`) para evitar el
conflicto.

El workflow necesita, una sola vez: Settings → Actions → General → «Allow
GitHub Actions to create and approve pull requests».
