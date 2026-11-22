{ config, pkgs, lib, ... }: 

{
  options = {
    cloudTools.enable = lib.mkEnableOption "Enable installation of cloud / infrastructure CLIs (awscli2)";
  };

  config = lib.mkIf config.cloudTools.enable {
    environment.systemPackages = with pkgs; [
        awscli2
    ];
  };
}
