{ ... }:

# HOW Homebrew runs on this host (the two hosts run different Homebrew versions).
# Turned on/off with `homebrew.enable` in ./default.nix.
# WHICH casks/brews/MAS apps are installed: darwinModules/homebrewPackages.nix
{
  homebrew = { 
    onActivation = {
      autoUpdate = true;
      # This host's Homebrew is pinned by nix-homebrew (brew-src 5.0.3 in
      # flake.lock), NOT the self-updating Homebrew 7 that m4Pro runs. 5.0.3
      # still has `brew bundle --cleanup` and has no `--force-cleanup` flag
      # (added in 5.1.15) and no tap trust (added in 6.0), so use the plain
      # nix-darwin 25.05 behaviour (never add extraFlags copied from m4Pro).
      #
      # cleanup = "none": Homebrew installs/upgrades what is declared but never
      # uninstalls anything. Several casks dropped macOS 12 support
      # (google-chrome, google-drive, camunda-modeler) and are no longer
      # declared for this host; "none" keeps their already-installed versions
      # on disk instead of zapping them. To remove an app here, uninstall it by
      # hand: `brew uninstall --cask --zap <name>`.
      cleanup = "none";
      upgrade = true;
    };

    # brewPrefix = "/opt/homebrew/bin";

    # global = {
    #   brewfile = true;        # Exporta el Brewfile de nix-darwin a una ruta fija y lo usa
    #   lockfiles = false;      # Previene errores de escritura al intentar generar lockfiles en la store
    # };

    caskArgs = {
      appdir = "~/Applications";
      # require_sha = true;
    };
  };
}
