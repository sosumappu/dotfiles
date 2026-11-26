let
  module = {
    generic = {pkgs, ...}: {
      my.user.packages = [pkgs.rex];
    };

    homeManager = {
      config,
      myConfig,
      ...
    }: {
      xdg.configFile."rex".source =
        config.lib.file.mkOutOfStoreSymlink "${myConfig.dotfilesDir}/config/rex";
    };
  };
in {
  flake = {
    modules = {
      generic.rex = module.generic;
      homeManager.rex = module.homeManager;
    };
  };
}
