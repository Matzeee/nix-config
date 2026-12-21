{ ... }:
{
  flake.modules.homeManager.firefox = {
    programs.firefox = {
      enable = true;
      policies = {
        DisableTelemetry = true;
        DisablePocket = true;
      };
      profiles.default = { };
    };
  };
}
