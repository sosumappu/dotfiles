{inputs, ...}: let
  host = inputs.self.lib.mkDarwin "x86_64-darwin" "erdnase";

  hostConfiguration = {pkgs, ...}: {
    networking = {hostName = "erdnase";};

    my = {
      username = "localhost";
      website = "https://vinceromedia.co";
      company = "Vincero";
      devFolder = "code";
      modules = {
        # my.email and modules.mail.accounts live in the `private` flake
        # input (see ./private/README.md).
        syncthing = {
          peers = ["berry"];
          folders = {
            code = {
              path = "~/code";
              devices = ["berry"];
              type = "sendreceive";
            };
            sync = {
              path = "~/sync";
              devices = ["berry"];
              type = "sendreceive";
            };
          };
        };
      };
      user = {
        packages = with pkgs; [
          graph-easy
          graphviz
          mermaid-cli
          git-filter-repo
          git-lfs
          git-sizer
          httpstat
          k9s
          lazydocker
          llm-agents.pi
          entr
        ];
      };
    };

    homebrew = {
      taps = [
        "atlassian-labs/acli"
      ];

      casks = [
        "loom"
        "bitwarden"
        "docker-desktop"
        "ngrok"
        "figma"
        "visual-studio-code"
        "rawtherapee"
        "inkscape"
        "google-chrome"
        "cursor"
        "calibre"
        "garmin-express"
      ];

      brews = [
        "atlassian-labs/acli/acli"
      ];
    };
  };

  systemImports = [
    # nixpkgs 26.11 dropped x86_64-darwin; pin this host to 26.05-darwin.
    ({lib, config, ...}: {
      nixpkgs.pkgs = import inputs.nixpkgs-intel-darwin {
        system = "x86_64-darwin";
        overlays = inputs.self.lib.commonOverlays;
        config.allowUnfree = true;
      };
      # nix-darwin rejects nixpkgs.config alongside an external pkgs instance.
      nixpkgs.config = lib.mkForce {};
      home-manager.users.${config.my.username} = {
        # linkApps asserts aarch64-darwin-only after the 26.11 cycle.
        targets.darwin.linkApps.enable = false;
        # HM version skew with nixpkgs-26.05-darwin is intentional.
        home.enableNixpkgsReleaseCheck = false;
      };
    })
    (inputs.self.lib.mkFeatureModule "darwin" {
      features = [
        "system-base"
        "defaults"
        "shell"
        "colima"
        "skhd"
        "yabai"
        "sketchybar"
        "git"
        "jujutsu"
        "ssh"
        "wezterm"
        "bat"
        "yazi"
        "ripgrep"
        "tmux"
        "misc"
        "node"
        "go"
        "rust"
        "java"
        "iac"
        "kubernetes"
        "unison"
        "python"
        "quarto"
        "tex"
        "agenix"
        "vim"
        "gui"
        "ai"
        "gpg"
        "mail"
        "mpv"
        "kitty"
        "rex"
        "zk"
        "discord"
        "bun"
        "zathura"
        "syncthing"
      ];
    })
    hostConfiguration
  ];
in {
  flake.modules.darwin.erdnase = {
    imports = systemImports;
  };

  flake = {
    darwinConfigurations = host;
    erdnase = host.erdnase.system;
  };
}
