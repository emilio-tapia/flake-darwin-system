{ ... }:

# HOW Homebrew runs on this host (the two hosts run different Homebrew versions).
# Turned on/off with `homebrew.enable` in ./default.nix.
# WHICH casks/brews/MAS apps are installed: darwinModules/homebrewPackages.nix
{
  homebrew = { 
    onActivation = {
      autoUpdate = true;
      # nix-darwin 26.05 emits `--zap --force-cleanup` itself (the form
      # Homebrew 7 requires), so no extraFlags workaround is needed here.
      cleanup = "zap";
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
