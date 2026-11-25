let
  module = {
    generic = {pkgs, ...}: {
      my.user.packages = with pkgs; [zk];
    };

    darwin = {
      config,
      lib,
      pkgs,
      ...
    }: let
      homeDir = config.my.user.home;
      notesDir = "${homeDir}/sync/notes";
      notesIndex = [
        (lib.getExe pkgs.neovim-unwrapped)
        "--headless"
        "--clean"
        "-u"
        "NONE"
        "-l"
        "${homeDir}/.dotfiles/config/nvim/lua/_/notes/cli.lua"
        "--"
      ];
      notesEnvironment = {
        NOTES_DIR = notesDir;
        ZK_NOTEBOOK_DIR = notesDir;
        XDG_CACHE_HOME = "${homeDir}/.cache";
      };
    in {
      imports = [module.generic];

      config = {
        my.user.packages = with pkgs; [watchexec];

        launchd.user.agents = {
          "notes-index" = {
            serviceConfig = {
              ProgramArguments =
                [
                  (lib.getExe pkgs.watchexec)
                  "--shell=none"
                  "--debounce"
                  "10s"
                  "--watch"
                  notesDir
                  "--exts"
                  "md,markdown"
                  "--ignore"
                  "**/.obsidian/**"
                  "--ignore"
                  "**/.zk/**"
                  "--"
                ]
                ++ notesIndex
                ++ ["--quiet"];
              RunAtLoad = true;
              KeepAlive = true;
              ProcessType = "Background";
              LowPriorityIO = true;
              StandardOutPath = "${homeDir}/Library/Logs/notes-index-output.log";
              StandardErrorPath = "${homeDir}/Library/Logs/notes-index-error.log";
              EnvironmentVariables = notesEnvironment;
            };
          };

          "notes-embed" = {
            serviceConfig = {
              ProgramArguments =
                notesIndex
                ++ [
                  "--quiet"
                  "--embed"
                ];
              StartInterval = 60 * 60;
              ProcessType = "Background";
              LowPriorityIO = true;
              StandardOutPath = "${homeDir}/Library/Logs/notes-embed-output.log";
              StandardErrorPath = "${homeDir}/Library/Logs/notes-embed-error.log";
              EnvironmentVariables = notesEnvironment;
            };
          };
        };
      };
    };

    homeManager = {
      config,
      myConfig,
      ...
    }: {
      xdg.configFile =
        config.lib.file.mkOutOfStoreTree {
          source = ../../../../config/zk/templates;
          sourceRoot = "${myConfig.dotfilesDir}/config/zk/templates";
          targetRoot = "zk/templates";
        }
        // {
          "zk/config.toml".source =
            config.lib.file.mkOutOfStoreSymlink "${myConfig.dotfilesDir}/config/zk/config.toml";
        };
    };
  };
in {
  flake = {
    modules = {
      generic.zk = module.generic;
      darwin.zk = module.darwin;
      homeManager.zk = module.homeManager;
    };
  };
}
