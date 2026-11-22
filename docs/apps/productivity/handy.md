---
name: Handy
source: homebrew-cask
cask: handy
host: [m4Pro]
category: productivity
homepage: https://handy.computer/
price: free
license: open-source
tags: [speech-to-text, dictation, accessibility, ai, offline]
---

# Handy

App de **dictado / speech-to-text** para macOS, de [cjpais](https://github.com/cjpais/Handy).
Pulsas un atajo, hablas, y transcribe a texto en cualquier app. Open-source y con
transcripción **local/offline** (sin enviar audio a la nube).

## Para qué la tengo

- Dictar texto rápido en cualquier campo (notas, chats, código, prompts).
- Alternativa libre/local al dictado de macOS, con modelos propios.

## Requisitos

- macOS 13 o superior. Intel y Apple Silicon.
- Permisos de **Micrófono** y **Accesibilidad** (para insertar texto en otras apps);
  se conceden en *Ajustes del sistema → Privacidad y seguridad* la primera vez.

## Gestión (Nix)

- **Fuente:** `homebrew-cask` → declarada en `darwinModules/homebrewPackages.nix` (`"handy" = onlyM4;`).
- Se instala/actualiza en el próximo `darwin-rebuild switch --flake .#m4Pro`.
- Para quitarla: borra `"handy"` de la lista de casks y reconstruye (el `cleanup =
  "zap"` del host la desinstala por completo).
- Solo está en **m4Pro** (los casks se gestionan por host; macbookPro no la tiene).

## Notas

- La config de modelo/atajo vive en la propia app (no declarativa en Nix).
