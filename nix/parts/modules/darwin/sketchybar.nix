let
  module = {
    config,
    pkgs,
    ...
  }: let
    inherit (config.my) dotfilesDir;
  in {
    config = {
      # Leaving `config` empty makes the service read
      # ~/.config/sketchybar/sketchybarrc, linked below. The bar covers the
      # menu bar, which the darwin defaults already auto-hide.
      services.sketchybar = {
        enable = true;
        extraPackages = [pkgs.jq];
      };

      # The Lua config uses sbarlua + the app-font glyph set; sketchybar
      # itself is provided by services.sketchybar above.
      my.user.packages = with pkgs; [
        sketchybar-app-font
        sbarlua
      ];

      # Link the config out of the store so it stays live-editable without
      # a rebuild.
      home-manager.users."${config.my.username}" = {config, ...}: {
        xdg.configFile."sketchybar".source =
          config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/config/sketchybar";
      };
    };
  };
in {
  flake.modules.darwin.sketchybar = module;
}
