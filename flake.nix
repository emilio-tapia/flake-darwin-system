{

  description = "Emilio Mac Nix-Darwin Flake";

  inputs = {
    # --- current release: m4Pro (Apple Silicon) ---
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-26.05-darwin";
    nix-darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # --- legacy release: macbookPro (Intel, 2015, macOS 12 Monterey) ---
    # nixpkgs 25.11+ requires macOS 14, so this host can never leave 25.05.
    # Pinned to exact revisions (not branches): the 25.05 branches are EOL and
    # `nix flake update` must not move this host.
    nixpkgs-legacy.url = "github:nixos/nixpkgs/ac62194c3917d5f474c1a844b6fd6da2db95077d";
    nix-darwin-legacy.url = "github:nix-darwin/nix-darwin/d76299b2cd01837c4c271a7b5186e3d5d8ebd126";
    nix-darwin-legacy.inputs.nixpkgs.follows = "nixpkgs-legacy";
    home-manager-legacy.url = "github:nix-community/home-manager/44831a7eaba4360fb81f2acc5ea6de5fde90aaa3";
    home-manager-legacy.inputs.nixpkgs.follows = "nixpkgs-legacy";

    determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/0.1";
    nix-homebrew.url = "github:zhaofengli-wip/nix-homebrew";
    # No `follows` on purpose: both hosts use this module, and following the
    # 26.05 nixpkgs would build it with a macOS 14 minimum that macbookPro
    # (macOS 12) cannot run.
    mac-app-util.url = "github:hraban/mac-app-util";
    lazyvim = {
      url = "github:LazyVim/starter";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, nix-darwin, home-manager, determinate, nix-homebrew, mac-app-util, ... }@inputs:
  let

    # tmux 3.4 introduced an OSC 10/11 colour-query feature that, on tmux 3.5a,
    # leaks the terminal's reply into the pane at client attach — it shows up as
    # "10;rgb:.../11;rgb:..." before the prompt. This is an open upstream bug
    # (tmux/tmux#4634) with no fix and no option to disable the feature, so we
    # pin tmux to the last 3.3 release, which predates the feature entirely.
    tmuxPin = final: prev: {
      tmux = prev.tmux.overrideAttrs (_: rec {
        version = "3.3a";
        src = prev.fetchFromGitHub {
          owner = "tmux";
          repo = "tmux";
          rev = version;
          sha256 = "sha256-SygHxTe7N4y7SdzKixPFQvqRRL57Fm8zWYHfTpW+yVY=";
        };
      });
    };

    # Each host builds against one release: a matched nixpkgs / nix-darwin /
    # home-manager triple. Hosts on different releases share module *files*,
    # but each file is evaluated against its own host's release.
    releases = {
      current = { inherit nixpkgs nix-darwin home-manager; };
      legacy = {
        nixpkgs = inputs.nixpkgs-legacy;
        nix-darwin = inputs.nix-darwin-legacy;
        home-manager = inputs.home-manager-legacy;
      };
    };

    # Development tools modules
    devModules = [
      ./darwinModules/development/devTools.nix
      ./darwinModules/development/cloudTools.nix
      ./darwinModules/development/terminalTools.nix
      ./darwinModules/development/customPackages.nix
    ];

    # Function to create Home Manager configurations
    mkHomeConfiguration = { system, hostName, user, release ? releases.current }:
      release.home-manager.lib.homeManagerConfiguration {
        pkgs = import release.nixpkgs {
          inherit system;
          config.allowUnfree = true;
          overlays = [ tmuxPin ];
        };
        modules = [
          ./home_manager/${user}_${hostName}.nix
        ];
        extraSpecialArgs = { inherit inputs; };
      };

    # Function to create Darwin configurations
    mkDarwinSystem = { system, hostName, user, release ? releases.current, extraModules ? [] }:
      release.nix-darwin.lib.darwinSystem {
        inherit system;
        pkgs = import release.nixpkgs {
          inherit system;
          config.allowUnfree = true;
          overlays = [ tmuxPin ];
        };
        specialArgs = {
          inherit self inputs;
          inherit hostName user;
        };

        modules = [
          determinate.darwinModules.default
          release.home-manager.darwinModules.home-manager
          mac-app-util.darwinModules.default
          nix-homebrew.darwinModules.nix-homebrew
          ./darwinModules/systemDefaults.nix
          ./darwinModules/desktopApps.nix
          ./darwinModules/fontPackage.nix
        ] ++ devModules ++ extraModules ++ [
          ({ config, pkgs, ... }: {

            system.primaryUser = user;

            # Host-specific files
            imports = [
              ./hosts/${hostName}/hardware-configuration.nix
              ./hosts/${hostName}/configuration.nix
              ./hosts/${hostName}/darwin-configuration.nix
              ./hosts/${hostName}/dev-tools.nix
              ./hosts/${hostName}/homeBrew.nix
            ];

            # Home Manager configuration
            home-manager = {
              backupFileExtension = "backup";
              useGlobalPkgs = true;
              useUserPackages = true;
              users.${user} = import ./home_manager/${user}_${hostName}.nix;
              extraSpecialArgs = { inherit inputs; };
            };

            # Consolidated Homebrew configuration
            nix-homebrew = {
              enable = (system == "x86_64-darwin"); # Only enable for Intel
              enableRosetta = (system == "aarch64-darwin");
              inherit user;
              autoMigrate = true;
            };

            # Architecture-specific settings
            nixpkgs = {
              config.allowUnfree = true;
              hostPlatform = system;
            };
          })
        ];
      };
  in {
    darwinConfigurations = {
      macbookPro = mkDarwinSystem {
        system = "x86_64-darwin";
        hostName = "macbookPro";
        user = "admin";
        release = releases.legacy;
      };
      m4Pro = mkDarwinSystem {
        system = "aarch64-darwin";
        hostName = "m4Pro";
        user = "emilio";
      };
    };

    homeConfigurations = {
      "admin@macbookPro" = mkHomeConfiguration {
        system = "x86_64-darwin";
        hostName = "macbookPro";
        user = "admin";
        release = releases.legacy;
      };
      "emilio@m4Pro" = mkHomeConfiguration {
        system = "aarch64-darwin";
        hostName = "m4Pro";
        user = "emilio";
      };
    };
  };
}