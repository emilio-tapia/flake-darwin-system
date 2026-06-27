# Runbook — dirsearch

**Qué es:** brute-forcer de rutas y directorios web. Prueba una wordlist contra
una URL para descubrir endpoints, paneles, archivos y directorios ocultos.

**Versión instalada:** `dirsearch v0.4.3`
**Declarado en:** `darwinModules/development/customPackages.nix:36`
(`(pip.toPythonApplication pip.dirsearch)`, activado por `customPackages.enable`)

> ⚠️ **Solo para objetivos autorizados** (pentest con permiso escrito, CTF,
> laboratorios propios). Lanzar esto contra un dominio ajeno sin consentimiento
> es ilegal y deja huella en sus logs.

---

## Cómo se invoca (importante)

Nix **no** deja un archivo `dirsearch.py`; instala un ejecutable envuelto con su
propio Python y dependencias en el `PATH`:

```
/run/current-system/sw/bin/dirsearch  →  /nix/store/…python3.13-dirsearch-0.4.3/bin/dirsearch
```

Por eso se llama como comando, desde **cualquier** carpeta:

| ❌ Mal (modo repo clonado)           | ✅ Bien (modo Nix)        |
|--------------------------------------|---------------------------|
| `python3 dirsearch.py -u <url>`      | `dirsearch -u <url>`      |
| `python3 dirsearch.py -e php -u ...` | `dirsearch -e php -u ...` |

Si ves `can't open file '.../dirsearch.py': No such file or directory`, es que
estás usando la sintaxis del repo en vez del comando de Nix.

```bash
dirsearch --version       # comprobar que está disponible
command -v dirsearch      # ver la ruta del ejecutable
```

---

## Recetas comunes

### Escaneo básico

```bash
dirsearch -u https://ejemplo.com
```

Usa la wordlist por defecto (`dicc.txt`, ~9.000 entradas) que viene empacada en
el paquete de Nix.

### Con extensiones (lo más habitual)

```bash
# Sustituye el keyword %EXT% de la wordlist por estas extensiones
dirsearch -u https://ejemplo.com -e php,html,js,txt

# Forzar: añade las extensiones a TODA entrada (no solo a las que tienen %EXT%)
dirsearch -u https://ejemplo.com -e php,bak,old -f
```

### Filtrar por código de estado

```bash
# Mostrar solo 200 y 301
dirsearch -u https://ejemplo.com -i 200,301

# Ocultar ruido (404 ya se oculta solo; quitar redirecciones y errores)
dirsearch -u https://ejemplo.com -x 301,302,500-599
```

### Recursivo

```bash
# Re-escanear los directorios encontrados
dirsearch -u https://ejemplo.com -r

# Limitar la profundidad de la recursión
dirsearch -u https://ejemplo.com -r -R 2
```

### Wordlist propia

```bash
dirsearch -u https://ejemplo.com -w /ruta/a/mi-wordlist.txt
# Varias separadas por comas:
dirsearch -u https://ejemplo.com -w lista1.txt,lista2.txt
```

> La wordlist por defecto (`dicc.txt`) está dentro del store de Nix. Para
> localizarla en tu máquina actual:
> ```bash
> find "$(dirname "$(readlink -f "$(command -v dirsearch)")")/.." -name dicc.txt
> ```

### Guardar reporte

```bash
# Formatos: simple, plain, json, xml, md, csv, html, sqlite
dirsearch -u https://ejemplo.com -e php,html -o reporte.json --format=json
dirsearch -u https://ejemplo.com -o resultados.md --format=md
```

### Varios objetivos

```bash
dirsearch -l urls.txt                 # un archivo con una URL por línea
cat urls.txt | dirsearch --stdin      # desde STDIN
dirsearch --cidr 10.0.0.0/24          # un rango CIDR
```

### Pasar desapercibido / no tumbar el server

```bash
dirsearch -u https://ejemplo.com \
  --random-agent \      # User-Agent aleatorio por request
  -t 10 \               # menos threads (default suele ser alto)
  --delay 0.3 \         # pausa entre requests
  --max-rate 20         # tope de requests por segundo
```

### Autenticación / headers / cookies

```bash
dirsearch -u https://ejemplo.com --auth user:pass --auth-type basic
dirsearch -u https://ejemplo.com --auth "<token>" --auth-type bearer
dirsearch -u https://ejemplo.com -H "X-API-Key: abc123" -H "Referer: https://x"
dirsearch -u https://ejemplo.com --cookie "session=deadbeef"
```

### A través de proxy (p. ej. Burp)

```bash
dirsearch -u https://ejemplo.com --proxy http://127.0.0.1:8080
dirsearch -u https://ejemplo.com --tor          # red Tor como proxy
```

---

## Flags de referencia rápida

| Flag | Significado |
|------|-------------|
| `-u, --url` | URL objetivo (repetible) |
| `-l, --url-file` | archivo con lista de URLs |
| `-e, --extensions` | extensiones separadas por coma (`php,html`) |
| `-f, --force-extensions` | añadir extensiones a todas las entradas |
| `-w, --wordlists` | wordlist(s) propia(s), separadas por coma |
| `-t, --threads` | número de threads |
| `-r, --recursive` | fuerza bruta recursiva |
| `-R, --max-recursion-depth` | profundidad máxima de recursión |
| `-i, --include-status` | incluir solo estos códigos (`200,300-399`) |
| `-x, --exclude-status` | excluir estos códigos |
| `--exclude-sizes` | excluir respuestas por tamaño (`0B,4KB`) |
| `-F, --follow-redirects` | seguir redirecciones |
| `--random-agent` | User-Agent aleatorio por request |
| `--delay` / `--max-rate` | pausa entre requests / tope de req/s |
| `--proxy` / `--tor` | proxy HTTP/SOCKS / red Tor |
| `--auth` + `--auth-type` | credencial + tipo (basic, digest, bearer, ntlm, jwt, oauth2) |
| `-H, --header` | header HTTP (repetible) |
| `--cookie` | cookie |
| `--crawl` | descubrir rutas nuevas en las respuestas |
| `-o, --output` + `--format` | reporte a archivo y su formato |
| `-q, --quiet-mode` | modo silencioso |
| `--exclude-text` / `--exclude-regex` | filtrar respuestas por contenido |

Ver todo: `dirsearch --help`.

---

## Solución de problemas

| Síntoma | Causa / arreglo |
|---------|-----------------|
| `can't open file '.../dirsearch.py'` | Estás usando `python3 dirsearch.py`. Usa el comando `dirsearch` directamente. |
| Usa el Python de Homebrew | Irrelevante: el wrapper de Nix trae su propio intérprete. No mezcles con `python3`. |
| `dirsearch: command not found` | El módulo no está activo. Verifica `customPackages.enable = true;` y corre `darwin-rebuild switch --flake .#<host>`. |
| Demasiados falsos positivos / `429` | Baja `-t`, sube `--delay`, usa `--max-rate` y/o `--random-agent`. |
| Quiero otra wordlist más grande | Instala `seclists` y apunta `-w` a, p. ej., `.../Discovery/Web-Content/raft-large-directories.txt`. |

---

## Relación con el flake

- Se instala vía `customPackages.nix` (paquetes Python/Go/npm fuera de
  nixpkgs/homebrew), gateado por la opción `customPackages.enable`.
- Al venir de `python313Packages.dirsearch`, se actualiza con el resto de
  nixpkgs: `nix flake update` + `darwin-rebuild switch`.
- Para fijar otra versión habría que empaquetarla a mano (ver plantilla
  `mkPythonAppFromGitHub` en el mismo archivo).
