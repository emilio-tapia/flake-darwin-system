# Development — apps

IDEs/editores, clientes de API, bases de datos, contenedores, modelado. Ver la
[taxonomía general](../README.md#taxonomía).

| App | Fuente | Host | Para qué | Ficha |
|-----|--------|------|----------|-------|
| Cursor | cask | both | Editor/IDE con IA (fork de VS Code) | — |
| Bruno | cask | both | Cliente de API (REST/GraphQL), local-first | — |
| HTTPie Desktop | cask | — *(sin instalar)* | Cliente de API gráfico (`httpie-desktop` en `none`; el cask antiguo `httpie` ya no existe) | — |
| Sourcetree | cask | macbookPro | GUI de Git (comentado en m4Pro) | — |
| Camunda Modeler | cask | m4Pro | Modelado de procesos BPMN/DMN (el cask exige macOS 13+; fuera de macbookPro) | — |
| Docker Desktop | cask | m4Pro | Contenedores | [ficha](docker-desktop.md) |
| DBeaver | nix | — *(sin instalar)* | Cliente de base de datos universal (`dbeaver-bin` comentado en `desktopApps.nix`) | [ficha](dbeaver.md) |
| pgAdmin 4 | nix | both | Administración de PostgreSQL | — |
| Archi | nix | macbookPro | Modelado de arquitectura ArchiMate (eliminado de nixpkgs 25.11+, así que m4Pro ya no lo tiene) | — |
| cool-retro-term | cask | — *(sin instalar)* | Emulador de terminal retro (cask deshabilitado por Homebrew) | — |
| Royal TSX | cask | m4Pro | Gestor de conexiones remotas (RDP, SSH, VNC…) | — |
