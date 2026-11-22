{ self, pkgs, user, ... }:

# Intel MacBook Pro 2015, macOS 12 — release "legacy" (nixpkgs 25.05, frozen), see flake.nix
{
  imports = [ ./homeBrew.nix ];

  networking.hostName = "macbookPro";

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

  # Host-only packages
  environment.systemPackages = [
    pkgs.temurin-bin-8 # Java 8
  ];
  # environment.variables.JAVA_HOME = "${pkgs.temurin-bin-8}";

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
}
