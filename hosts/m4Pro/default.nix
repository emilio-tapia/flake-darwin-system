{ self, pkgs, user, ... }:

# Apple Silicon M4 Pro — release "current" (nixpkgs 26.05), see flake.nix
{
  imports = [ ./homeBrew.nix ];

  networking.hostName = "m4Pro";

  # Git commit hash shown by `darwin-version`
  system.configurationRevision = self.rev or self.dirtyRev or null;

  # State version for backwards compatibility — do not bump casually
  system.stateVersion = 5;

  # Necessary for using flakes on this system.
  nix.settings.experimental-features = "nix-command flakes";

  users.users.${user} = {
    home = "/Users/${user}";
    shell = "/bin/zsh";
  };

  # ---------------------------------------------------------------------------
  # Switches: set to false to turn a whole module off for this host.
  # Each one is defined by the shared module of the same name in darwinModules/.
  # ---------------------------------------------------------------------------
  systemDefaults.enable = true;   # darwinModules/systemDefaults.nix
  fontPackage.enable = true;      # darwinModules/fontPackage.nix
  desktopApps.enable = true;      # darwinModules/desktopApps.nix
  devTools.enable = true;         # darwinModules/development/devTools.nix
  terminalTools.enable = true;    # darwinModules/development/terminalTools.nix
  cloudTools.enable = true;       # darwinModules/development/cloudTools.nix
  customPackages.enable = true;   # darwinModules/development/customPackages.nix
  homebrew.enable = true;         # ./homeBrew.nix (activation settings + packages)
  maintenance.enable = true;      # darwinModules/maintenance.nix (monthly cleanup + Nix GC)
  updates.enable = true;          # darwinModules/updates.nix (monthly prepared update + `actualizar`)

  # sudo with Touch ID instead of the password (also inside tmux, via reattach).
  security.pam.services.sudo_local = {
    touchIdAuth = true;
    reattach = true;
  };
}
