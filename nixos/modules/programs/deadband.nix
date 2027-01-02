{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.deadband;
in
{
  options.programs.deadband = {
    enable = lib.mkEnableOption "Deadband, a configuration app for GameSir controllers and Logitech mice";
    package = lib.mkPackageOption pkgs "deadband" { };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];
    services.udev.packages = [ cfg.package ];
  };

  meta.maintainers = with lib.maintainers; [ keenanweaver ];
}
