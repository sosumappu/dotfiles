let
  module = {
    generic = {
      pkgs,
      lib,
      config,
      ...
    }: let
      inherit (config.home-manager.users."${config.my.username}") xdg;
    in {
      config = with lib; {
        environment.variables.PYTHONSTARTUP = "${xdg.configHome}/python/.pythonrc.py";

        my.user.packages = with pkgs; [
          (python3.withPackages (ps:
            with ps; [
              pip
              setuptools
              pynvim
              pylatexenc
              pandas
              numpy
              scipy
              statsmodels
              scikit-learn
              sympy
              matplotlib
              ipython ## for quarto
            ]))
          ruff
          basedpyright
          uv
          ty
        ];
      };
    };

    homeManager = {
      config,
      myConfig,
      ...
    }: {
      xdg.configFile =
        config.lib.file.mkOutOfStoreTree {
          source = ../../../../config/python;
          sourceRoot = "${myConfig.dotfilesDir}/config/python";
          targetRoot = "python";
        }
        // config.lib.file.mkOutOfStoreTree {
          source = ../../../../config/pip;
          sourceRoot = "${myConfig.dotfilesDir}/config/pip";
          targetRoot = "pip";
        }
        // config.lib.file.mkOutOfStoreTree {
          source = ../../../../config/uv;
          sourceRoot = "${myConfig.dotfilesDir}/config/uv";
          targetRoot = "uv";
        };
    };
  };
in {
  flake = {
    modules = {
      generic.python = module.generic;
      homeManager.python = module.homeManager;
    };
  };
}
