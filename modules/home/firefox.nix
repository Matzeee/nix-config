{ ... }:
{
  flake.modules.homeManager.firefox = {
    programs.firefox = {
      enable = true;
      policies = {
        DisableTelemetry = true;
        DisablePocket = true;
      };
      profiles.default.settings = {
        # Cache in RAM only. Tabs, cookies and logins are still saved to disk.
        "browser.cache.disk.enable" = false;
      };
    };
  };
}
