{ lib, hostName, ... }:

# Single source of truth for every Homebrew package, for every host.
#
# Each entry says which hosts install it:
#
#   "bruno"          = both;       # m4Pro and macbookPro
#   "docker-desktop" = onlyM4;     # m4Pro only
#   "sourcetree"     = onlyIntel;  # macbookPro only
#   "tradingview"    = none;       # declared but installed nowhere
#
# To enable/disable a package on a host, change the value on its line.
#
# HOW Homebrew runs (cleanup, upgrade, flags) is NOT here: the two hosts run
# different Homebrew versions, so that lives in hosts/<host>/homeBrew.nix.
#
# WARNING: m4Pro uses `cleanup = "zap"`: taking a package away from it
# uninstalls it AND deletes its settings on the next `darwin-rebuild switch`.
# macbookPro uses `cleanup = "none"`: packages taken away from it stay
# installed until removed by hand.
#
# macbookPro runs macOS 12 Monterey. Before giving it a cask, check the cask's
# minimum macOS with `brew info --cask <name>` ("Required: macOS >= N").

let
  both = [ "m4Pro" "macbookPro" ];
  onlyM4 = [ "m4Pro" ];
  onlyIntel = [ "macbookPro" ];
  none = [ ];

  enabledHere = lib.filterAttrs (_: hosts: lib.elem hostName hosts);

  # ---------------------------------------------------------------- GUI apps
  casks = {
    # Development
    "cursor" = both;
    "bruno" = both;
    "docker-desktop" = onlyM4; # needs macOS 14+
    "camunda-modeler" = onlyM4; # needs macOS 13+ (macbookPro is on 12)
    "royal-tsx" = onlyM4;
    "sourcetree" = onlyIntel;
    "android-platform-tools" = onlyM4; # adb / fastboot
    "httpie-desktop" = none; # (the old cask name `httpie` no longer exists)
    "cool-retro-term" = none; # cask disabled upstream by Homebrew
    "dbschema" = none; # app runtime error on Intel
    "dbvisualizer" = none; # app runtime error on Intel
    "dbeaver-community" = none; # use the Nix package instead (desktopApps.nix)
    "wezterm" = none; # installed by Nix (programs.wezterm)

    # Browsers
    "google-chrome" = onlyM4; # needs macOS 13+ (macbookPro is on 12)

    # Design
    "figma" = both;
    "rightfont" = both;
    "sf-symbols" = onlyM4;

    # Media
    "iina" = onlyIntel;
    "losslesscut" = onlyIntel;
    "handbrake-app" = onlyIntel;
    "focusrite-control" = onlyM4;

    # Productivity
    "obsidian" = both;
    "handy" = onlyM4; # speech-to-text / dictado (cjpais, handy.computer); macOS 13+
    "typewhisper" = onlyM4; # needs macOS 14+
    "stirling-pdf" = onlyM4;

    # Utilities
    "google-drive" = onlyM4; # needs macOS 13+ (macbookPro is on 12)
    "omnidisksweeper" = both;
    "transmission" = both;
    "android-file-transfer" = both;
    "advanced-renamer" = onlyM4;
    "qlmarkdown" = onlyM4;
    "appcleaner" = none; # installed by Nix (desktopApps.nix)
    "sync" = none;

    # Finance
    "tradingview" = none;
  };

  # --------------------------------------------------------------- CLI tools
  # A name with two slashes (user/repo/formula) comes from a third-party tap.
  brews = {
    "jenv" = both;
    "mas" = both; # required by masApps below
    "pnpm" = both;
    "tree" = both;
    "poppler" = both;
    "llmfit" = both;
    "opencode" = onlyM4; # AI coding agent built for the terminal
    "models" = both; # TUI for browsing AI models and coding agents
    "whosthere" = both; # LAN discovery tool with a modern TUI
    "mole" = both; # Deep clean and optimize your Mac
    "snitch" = both; # TUI for inspecting network connections (netstat for humans)
    "bookokrat" = both; # terminal EPUB / PDF ebook reader
    "dnspyre" = both; # high QPS DNS benchmark
    "cronboard" = both; # manage cron jobs locally and on servers
    "gittype" = both; # code-typing game using your own source code

    # Third-party taps
    "gromgit/brewtils/taproom" = both;
    "domcyrus/rustnet/rustnet" = both;
    "mikalv/mcdu/mcdu" = both;
    "chojs23/tap/ec" = none; # native 3-way git conflict resolver
    "marcus/tap/sidecar" = none; # TUI dashboard for AI coding agents
    "jordond/tap/jolt" = none; # TUI battery and energy monitor
    "arimxyer/tap/aic" = none; # changelogs for popular AI coding assistants
    "andrewmd5/tap/dawn" = none; # distraction-free writing environment
    "miklosn/tap/cmdperf" = none; # benchmark and compare shell commands
    "Fguedes90/tap/lazycelery" = none; # TUI for Celery workers and tasks
    "conikeec/tap/mcp-probe" = none; # MCP protocol debugger TUI
    "Maniacsan/homebrew-torrra/torrra" = none;

    # Provided elsewhere
    "postgresql@16" = none; # services.postgresql (devTools.nix)
    "fzf" = none; # installed by home-manager
    "gitversion" = none;
  };

  # ----------------------------------------------------------- Mac App Store
  masApps = {
    "EZVIZ for Mac" = { id = 1594552558; hosts = both; };
    "SnippetsLab" = { id = 1006087419; hosts = both; };
    "WhatsApp Messenger" = { id = 310633997; hosts = both; };
    "Mini Calendar" = { id = 1088779979; hosts = both; };
  };
in
{
  homebrew.casks = lib.attrNames (enabledHere casks);
  homebrew.brews = lib.attrNames (enabledHere brews);
  homebrew.masApps = lib.mapAttrs (_: app: app.id)
    (lib.filterAttrs (_: app: lib.elem hostName app.hosts) masApps);
}
