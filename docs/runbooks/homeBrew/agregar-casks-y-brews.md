# Runbook — Añadir (o quitar) un cask / brew de Homebrew

**Qué cubre:** el flujo completo para meter una app de Homebrew en este flake y
que `darwin-rebuild switch` no reviente — incluyendo **el paso que siempre se
olvida y rompe el rebuild: confiar el tap**.

**Declarado en:** `darwinModules/homebrewPackages.nix` (qué se instala y en qué host) · `hosts/<host>/homeBrew.nix` (cómo corre Homebrew en cada host)
(cada host tiene el suyo; añadir en uno **no** lo añade en el otro)

---

## TL;DR — la checklist de 4 pasos

```bash
# 1. Confirma el nombre exacto ANTES de escribirlo en el .nix
brew info --cask <nombre>          # apps GUI
brew info --formula <nombre>       # CLI

# 2. Añade una línea en darwinModules/homebrewPackages.nix, dentro de casks = { … }
#    o brews = { … }, indicando los hosts:
#      "<nombre>" = both;       # m4Pro y macbookPro
#      "<nombre>" = onlyM4;     # solo m4Pro
#      "<nombre>" = onlyIntel;  # solo macbookPro
#      "<nombre>" = none;       # declarado, sin instalar
#    macbookPro corre macOS 12: mira "Required: macOS >= N" en el brew info.

# 3. Si el nombre lleva barras (user/repo/algo) es un tap de terceros: ya NO hay
#    que confiarlo a mano en m4Pro — nix-darwin 26.05 escribe `trusted: true`
#    en cada entrada del Brewfile (ver §3). En macbookPro (Homebrew 5.0.3) el
#    tap trust no existe, así que tampoco hace falta.

# 4. Rebuild
sudo darwin-rebuild switch --flake ~/.config/nix-darwin#m4Pro
```

Si sólo te acuerdas de una cosa de este runbook, que sea **el paso 3**.

---

## 0. ¿De verdad va en Homebrew?

Orden de preferencia en este repo (de más a menos declarativo):

1. **nixpkgs** → `environment.systemPackages` (darwinModules) o `home.packages`.
2. **Módulo de home-manager** (`programs.<x>`) si existe — mejor que el paquete pelado.
3. **`homebrew.casks`** → apps GUI que **no están en nixpkgs** (o cuya versión Nix
   está rota en macOS).
4. **`homebrew.brews`** → CLI que no está en nixpkgs 25.05 para tu arquitectura.

Antes de añadir a Homebrew, comprueba que no exista en Nix:

```bash
nix search nixpkgs <nombre>
```

Y ojo con los **duplicados**: varias entradas del `.nix` de Homebrew están
comentadas justo porque la tool ya la instala Nix (`fzf`, `appcleaner`,
`dbeaver-community`, `wezterm`). No instales lo mismo por dos vías.

---

## 1. Encontrar el nombre exacto

Los nombres de cask **cambian** (el caso clásico de este repo: `docker` pasó a
llamarse `docker-desktop`). Nunca lo adivines:

```bash
brew search <término>              # busca en formulae y casks
brew info --cask <nombre>          # confirma que existe y qué versión trae
```

`brew info` te dice de golpe si existe, la versión, y si ya lo tienes puesto:

```console
$ brew info --cask zed
==> zed (Zed): 1.14.2 (auto_updates)
Multiplayer code editor
https://zed.dev/
Not installed                      ← aún no está: toca añadirlo al .nix
From: https://github.com/Homebrew/homebrew-cask/blob/HEAD/Casks/z/zed.rb
```

Si el nombre no existe, esto es lo que sale (y es exactamente lo que verás
abortar el rebuild):

```console
$ brew info --cask nonexistent-app-xyz
Error: Cask 'nonexistent-app-xyz' is unavailable: No Cask with this name exists.

$ brew info --formula nonexistent-tool-xyz
Error: No available formula with the name "nonexistent-tool-xyz".
```

Cuando eso pasa dentro del switch, `brew bundle` **aborta entero**: se te queda
sin aplicar el resto del Brewfile, no sólo la línea mala.

> **Sobre los renombrados:** Homebrew suele dejar el nombre viejo como alias, así
> que `brew info --cask docker` hoy te responde con la ficha de
> `docker-desktop`. Cómodo para buscar, pero en el `.nix` escribe **siempre el
> nombre canónico** (el que sale en la primera línea del `info`), no el alias.

`brew search` hace matching difuso y devuelve bastante ruido — úsalo para
descubrir, y confirma siempre con `brew info`:

```console
$ brew search zed
zet          jed          bed
backblaze-downloader      font-zed-mono      font-zed-sans      ...
```

---

## 2. Dónde escribirlo

| Vas a instalar | Bloque en `homebrewPackages.nix` | Ejemplo |
|----------------|----------------------------|---------|
| App GUI (`.app`) | `casks = [ ... ]` | `"obsidian"` |
| CLI / fórmula | `brews = [ ... ]` | `"poppler"` |
| App del Mac App Store | `masApps = { ... }` | `"SnippetsLab" = 1006087419;` |

Para `masApps` necesitas el **ID numérico**, que te da `mas search`:

```console
$ mas search "SnippetsLab"
1006087419  SnippetsLab                     (2.6.4)     ← este ID
1639537757  Snippets Studio                 (26.5.2)
1469182443  SnipperApp 2                    (2.15.7)
```

```nix
masApps = {
  "SnippetsLab" = 1006087419;
};
```

La clave es sólo una etiqueta para ti; **lo que instala es el ID**. Comprueba lo
que ya tienes con `mas list`.

Convención del repo: comenta al lado qué es la tool si no es obvia por el nombre
(mira las líneas existentes, casi todas llevan `# ...`).

---

## 3. El paso del tap trust (lo que rompe el rebuild)

### Cuándo aplica

Cuando el nombre que añadiste tiene **barras**: `mikalv/mcdu/mcdu`. Eso significa que la fórmula no
está en el tap oficial de Homebrew, sino en el repo de un tercero.

### Por qué falla

Homebrew 6.0 activó **Tap Trust** por defecto. `brew bundle` —que es lo que
nix-darwin ejecuta durante la activación— se niega a cargar nada de un tap no
oficial hasta que lo confías explícitamente, y aborta el switch con:

```
Error: Refusing to load formula <user>/<repo>/<formula> from untrusted tap <user>/<repo>
```

### El fix (ya automatizado)

Depende del host, porque cada uno corre un Homebrew distinto:

- **m4Pro** (Homebrew 7 + nix-darwin 26.05): cada entrada de `brews`, `casks` y
  `taps` tiene una opción `trusted` que vale `true` por defecto, así que el
  Brewfile generado lleva

  ```ruby
  brew "mikalv/mcdu/mcdu", trusted: true
  ```

  `brew bundle` aplica esos `trusted: true` **antes** de cargar nada, así que en
  cada switch vuelve a confiar los taps aunque `~/.homebrew/trust.json` haya
  desaparecido (pasó varias veces). No hay nada que configurar; para *no*
  confiar una entrada, usa `{ name = "…"; trusted = false; }`.
- **macbookPro** (Homebrew 5.0.3 fijado por nix-homebrew): el tap trust llegó en
  Homebrew 6.0, así que este error no puede ocurrir ahí.

(Entre 2026-10-23 y la subida a 26.05 esto se hacía con un `homebrew.extraConfig`
que generaba líneas `tap "<user>/<repo>", trusted: true`; ya no existe.)

Si alguna vez necesitas hacerlo a mano (p. ej. un **cask** de un tap de
terceros, que la derivación no cubre):

```bash
brew trust --tap mikalv/mcdu
```

Acepta varios taps de una sola vez. Dos reglas:

- **Sin `sudo`.** La confianza se guarda en `~/.homebrew/trust.json` (modo 0600,
  o en `$XDG_CONFIG_HOME/homebrew/trust.json` si esa variable estuviera
  definida — en estas máquinas no lo está). La activación ejecuta
  `sudo --user=<tu-usuario> --set-home brew bundle ...`, o sea que lee **tu**
  home; si lo corres con `sudo` se escribe en el home de root y la activación no
  lo ve.
- **No hace falta declarar `homebrew.taps` en el `.nix`.** `brew bundle` crea el
  tap solo al ver el nombre completo `user/repo/formula`; las líneas `tap` que
  genera `extraConfig` sólo están para la confianza.

### El comando preflight (memorízalo)

Corre esto **antes** de cada rebuild. Lista los taps sin confiar y los confía;
si ya está todo bien, no hace nada:

```bash
brew tap-info --json $(brew tap) | jq -r '.[] | select(.trusted | not) | .name' | xargs brew trust --tap
```

Y para sólo **diagnosticar** sin tocar nada, dos formas:

```bash
# a) estado de cada tap
brew tap-info --json $(brew tap) | grep -E '"name"|"trusted"'

# b) qué diría el propio brew bundle sobre el Brewfile ya aplicado
brew bundle check --verbose \
  --file="$(grep -o '/nix/store/[a-z0-9]*-Brewfile' /run/current-system/activate | head -1)" \
  2>&1 | grep 'not trusted'
```

Con (b), silencio = todo confiado. Si algo falta, sale tal cual:

```
Warning: Cannot check whether mikalv/mcdu/mcdu is outdated because its tap
is not trusted. Run `brew trust --formula mikalv/mcdu/mcdu` to trust it.
```

> ⚠️ **`brew info` NO sirve para verificar esto.** Es tentador probar
> `brew info --formula user/repo/algo` y dar por bueno el exit 0, pero `info`
> carga la fórmula **sin** validar el trust: devuelve OK igual con el tap sin
> confiar (comprobado). Usa `brew tap-info` o `brew bundle check --verbose`.
>
> Y ojo con (b): comprueba el Brewfile de la **generación ya aplicada**, no el
> que estás a punto de construir. Si acabas de añadir un tap nuevo al `.nix`,
> ese aún no aparece ahí — para ese caso vale el comando preflight de arriba,
> que mira los taps realmente instalados.

### Ojo: esto se repite

La confianza sobrevive a los rebuilds, pero se ha perdido ya varias veces
(2026-06-27, 2026-08-06) — probablemente porque Homebrew se auto-actualiza
(`onActivation.autoUpdate = true`) y algún release resetea el store. Si el
rebuild vuelve a fallar por esto, no es que hicieras nada mal: relanza el
comando preflight.

**No uses `HOMEBREW_NO_REQUIRE_TAP_TRUST=1`.** Homebrew ya anunció que lo va a
quitar.

---

## 4. Rebuild

```bash
sudo darwin-rebuild switch --flake ~/.config/nix-darwin#m4Pro
```

Home-manager se activa solo dentro del mismo switch (está integrado como módulo
de nix-darwin) — no hay que correr nada aparte.

Si Homebrew no estuviera instalado, la activación **no falla**: imprime
`error: Homebrew is not installed, skipping...` y sigue. Es decir, un rebuild
"verde" no garantiza que tus casks se instalaran; verifícalo:

```bash
brew list --cask | grep <nombre>
brew list --formula | grep <nombre>
```

---

## 5. Quitar una app — cuidado con `zap`

Este repo tiene:

```nix
onActivation = { cleanup = "zap"; };   # m4Pro
```

> **macbookPro es distinto:** ahí `cleanup = "none"`. Homebrew instala y
> actualiza lo declarado pero nunca desinstala nada; así se conservan las
> versiones viejas de Chrome, Drive y Camunda cuyos casks dejaron macOS 12. Para
> quitar algo en ese host: `brew uninstall --cask --zap <nombre>` a mano. Todo lo
> que sigue en esta sección aplica solo a m4Pro.

(En m4Pro, nix-darwin 26.05 lo traduce a `brew bundle --zap --force-cleanup`, la
forma que exige Homebrew 7; en macbookPro, nix-darwin 25.05 genera
`brew bundle --cleanup --zap`, que es lo que entiende su Homebrew 5.0.3. **No
copies `extraFlags` de un host al otro**: `--force-cleanup` no existe en 5.0.3.)

Eso significa que **borrar una línea del `.nix` y hacer switch no sólo
desinstala la app: le hace `zap`**, o sea que se lleva también su configuración,
cachés y datos de soporte, y sin preguntar (`--force-cleanup` lo hace no
interactivo).

> ⚠️ **Comentar la línea NO te protege.** Es el error intuitivo: una línea
> comentada simplemente no llega al Brewfile generado, y para Homebrew "no está
> en el Brewfile" = "desinstálalo y zapéalo". Comentar y borrar tienen
> exactamente el mismo efecto sobre la app; lo único que conservas es la nota
> para tu yo futuro.
>
> Lo mismo vale para **cualquier cask que instalaste a mano** y nunca metiste al
> `.nix`: el siguiente switch se lo lleva. Compruébalo antes con
> `brew bundle cleanup --file=<Brewfile>` (sin `--force` sólo enseña, no borra),
> que lista un bloque `Would uninstall casks:`.

Si quieres conservar los datos, tienes dos salidas:

1. **Respáldalos primero** (`~/Library/Application Support/<app>`,
   `~/Library/Preferences/<bundle-id>.plist`) y luego deja que el switch la zapee.
2. **Baja el nivel de limpieza** para ese switch: con `cleanup = "uninstall"`
   desinstala pero **no** borra la configuración; con `cleanup = "none"` no toca
   nada y limpias tú a mano con `brew bundle cleanup --global --force`.

---

## Ejemplos completos

### Ejemplo A — un cask normal (tap oficial): Zed

Caso fácil, **no** necesita `brew trust` porque el nombre no lleva barras.

```console
$ brew info --cask zed
==> zed (Zed): 1.14.2 (auto_updates)
Multiplayer code editor
Not installed
```

```diff
  casks = [
    "iina"
    "httpie-desktop"
+   "zed"          # editor de código multiplayer
    "bruno"
  ];
```

```bash
sudo darwin-rebuild switch --flake ~/.config/nix-darwin#m4Pro
brew list --cask | grep zed          # verificación
```

---

### Ejemplo B — una fórmula de un tap de terceros: `mcdu`

**Este es el caso que rompe el switch.** El nombre lleva barras
(`mikalv/mcdu/mcdu`) → tap de terceros → hay que confiarlo.

```diff
  brews = [
    "poppler"
+   "mikalv/mcdu/mcdu"    # TUI interactivo para Homebrew
  ];
```

Si haces el rebuild ahora mismo, revienta:

```
Error: Refusing to load formula mikalv/mcdu/mcdu from untrusted tap mikalv/mcdu
```

El fix, **antes** del switch:

```console
$ brew trust --tap mikalv/mcdu
Trusted tap: mikalv/mcdu
```

Y compruebas que quedó:

```console
$ brew trust --json v1
{
  "taps": [
    "mikalv/mcdu",
    "mikalv/mcdu"
  ],
  "formulae": [],
  "casks": [],
  "commands": []
}
```

Ahora sí, `sudo darwin-rebuild switch --flake ~/.config/nix-darwin#m4Pro`.

> No hace falta añadir `taps = [ "mikalv/mcdu" ]` al `.nix`: `brew bundle`
> crea el tap solo a partir del nombre completo. Lo único que le falta es tu
> confianza.

---

### Ejemplo C — varios taps de golpe (el caso de este repo)

Los tres taps de terceros que ya usa `m4Pro`, en un solo comando:

```console
$ brew trust --tap mikalv/mcdu
Trusted tap: mikalv/mcdu
Trusted tap: mikalv/mcdu
```

Esto es idempotente: si ya estaban confiados, no rompe nada.

---

### Ejemplo D — una app del Mac App Store

```console
$ mas search "Mini Calendar"
1088779979  Mini Calendar   (1.6.0)
```

```diff
  masApps = {
    "SnippetsLab" = 1006087419;
+   "Mini Calendar" = 1088779979;
  };
```

Requisito: estar logueado en la App Store con la cuenta que compró la app.

---

### Ejemplo E — quitar una app (y qué pasa con sus datos)

Las dos formas de "quitarla" del `.nix` hacen **lo mismo** a la app: en el
siguiente switch se desinstala y se le hace `zap` (adiós configuración).

```diff
  casks = [
-   "transmission"                                     ← borrada
+   # "transmission"   # retirado 2026-08-06            ← comentada: MISMO efecto
  ];
```

Comentar sólo conserva la nota de por qué la quitaste, que es la convención del
repo — pero no salva los datos. Si te importan, respáldalos antes:

```bash
cp -R ~/Library/Application\ Support/Transmission ~/Desktop/backup-transmission
```

Antes de cualquier switch puedes ver **exactamente** qué se va a llevar la
limpieza (sin `--force` sólo enseña):

```console
$ brew bundle cleanup --file="$(grep -o '/nix/store/[a-z0-9]*-Brewfile' /run/current-system/activate | head -1)"
Would uninstall casks:
android-platform-tools
Would `brew cleanup`:
Would remove: /Users/emilio/Library/Caches/Homebrew/...
```

Ese `android-platform-tools` del ejemplo es real: está instalado a mano y **no**
está en el `.nix`, así que el próximo switch lo desinstala. Si lo quieres
conservar, añádelo a `casks`.

---

## Cuando una entrada existente deja de funcionar

Los nombres de Homebrew cambian con el tiempo y el switch aborta en el paso
`Homebrew bundle...` (todo lo posterior, incluido home-manager, no se activa).
Tres casos vistos el 2026-12-31:

| Síntoma en el switch | Causa | Arreglo |
|----------------------|-------|---------|
| `No available formula with the name "user/repo/x"` | La fórmula se mudó del tap de terceros a `homebrew/core` (pasó con `taproom` y `rustnet`) | Cambia la entrada a `"x"` y, **antes del switch**, `brew uninstall x`: Homebrew no instala el mismo nombre desde otro tap encima del anterior |
| `Cask 'x' has been disabled because it is discontinued upstream` | El cask fue retirado (`buttercup`) | Ponlo en `none` con una nota |
| `Warning: x was renamed to y` | Cask renombrado (`cursor` → `grok-build-app`). Solo es un aviso | Cambia la entrada a `y`. Ojo: al hacerlo `brew bundle` **actualiza** el cask aunque tenga auto-actualización |

Para revisar todo lo declarado de una vez, sin tocar nada:

```bash
brew bundle check --verbose \
  --file="$(grep -o '/nix/store/[a-z0-9]*-Brewfile' /run/current-system/activate | head -1)"
brew doctor
```

`brew info` de un cask deshabilitado sale sin error; el estado está en
`brew info --json=v2 --cask <x>` (`deprecated` / `disabled`).

## Troubleshooting

| Síntoma | Causa | Solución |
|---------|-------|----------|
| `Error: Refusing to load formula X from untrusted tap` | Tap de terceros sin confiar (Homebrew 6.0) | Para `brews` lo cubre `extraConfig` (§3); si sale igual, `brew trust --tap <user>/<repo>` |
| `Error: Unable to remove some files. Please enable Full Disk Access for your terminal` al zapear un cask | El `zap` intenta borrar archivos protegidos por macOS (p. ej. `~/Library/Application Support/com.apple.sharedfilelist/...`) | Ajustes del Sistema → Privacidad y seguridad → Acceso total al disco → activa la app de terminal desde la que haces el switch, reiníciala y repite el switch |
| `Error: Cask 'x' is unavailable` / `No available formula` | Nombre mal escrito o renombrado upstream | `brew search <x>` y corrige el `.nix` |
| `Error: Calling the --cleanup switch is disabled!` durante el switch | Homebrew 7.0 eliminó el flag `--cleanup`; nix-darwin 25.05/25.11 lo siguen pasando con `cleanup = "uninstall"`/`"zap"` (arreglado en 26.05, nix-darwin#1787) | Resuelto en m4Pro al subir a nix-darwin 26.05 (`cleanup = "zap"` a secas). No aplica a macbookPro: su Homebrew 5.0.3 todavía acepta `--cleanup` |
| `brew bundle` pide `--force` / `--force-cleanup` | Guard de Homebrew 5.1.15 para desinstalar sin confirmación | m4Pro: nix-darwin 26.05 ya pasa `--force-cleanup`. macbookPro: su Homebrew 5.0.3 es anterior al guard |
| El switch pasa pero la app no está | Homebrew no encontrado → activación lo saltó | `brew --version`; luego `brew list --cask` |
| Desapareció una app que instalaste a mano | No está en el `.nix` → `cleanup = "zap"` la barrió | Añádela a `casks` si la quieres; ver §5 y el dry-run de `brew bundle cleanup` |
| `brew info` dice OK pero el switch sigue fallando por trust | `brew info` no valida el trust | Verifica con `brew tap-info` o `brew bundle check --verbose` (§3) |

---

## 6. Documentar la app (convención del repo)

Después de instalarla, añade su ficha al catálogo:

- App GUI → `docs/apps/<categoría>/<app>.md` + fila en el `README.md` de esa categoría.
- CLI/TUI con uso no obvio → runbook en `docs/runbooks/homeBrew/<tool>.md`.

Con frontmatter YAML (`name`, `homepage`, `category`, `source: homebrew-cask`,
`host`, `price`…). Las carpetas van **por propósito**, no por origen.
