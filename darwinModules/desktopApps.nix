{ config, pkgs, lib, ... }: 

{
  options = {
    desktopApps.enable = lib.mkEnableOption "Enable installation of common desktop applications";
  };

  config = lib.mkIf config.desktopApps.enable {
    environment.systemPackages = with pkgs; [
      vlc-bin             # Media player
    #   firefox         # Web browser
      thunderbird     # Email client
      # dbeaver-bin         # Universal database tool _ version 24.3
      # brave
      # slack
      audacity
      # bitwarden-desktop
    #   bitwarden-cli
    #   keepassxc
      # keepass
      # responsively-app
      xld
      # vscode   # ya no lo uso mucho
      teams
      # android-studio
      appcleaner
      # camunda-modeler # didn't work intel
      # cool-retro-term # didn't work intel
      pgadmin4
      # davinci-resolve-studio
    ]
    # Removed from nixpkgs in 25.11 (upstream asked not to be packaged), so it
    # only exists for hosts still on the legacy 25.05 release (macbookPro).
    ++ lib.optionals (lib.versionOlder lib.trivial.release "25.11") [ pkgs.archi ];
  };
}
