{
  systems = [
    "aarch64-darwin"
    "x86_64-darwin"
    "x86_64-linux"
    "aarch64-linux"
  ];

  imports = [
    ./lib.nix
    ../modules/base/default.nix
    ../modules/darwin/default.nix
    ../modules/nixos/default.nix
    ../modules/shared/tex.nix
    ../modules/nixos/gaming.nix
    ../modules/shared/quarto.nix
    ../modules/shared/rex.nix
    ../modules/darwin/karabiner.nix
    ../modules/darwin/skhd.nix
    ../modules/darwin/yabai.nix
    ../modules/darwin/colima.nix
    ../modules/darwin/sketchybar.nix
    ../modules/shared/user-shell.nix
    ../modules/shared/mail.nix
    ../modules/shared/gui.nix
    ../modules/shared/ssh.nix
    ../modules/shared/git.nix
    ../modules/shared/bat.nix
    ../modules/shared/ripgrep.nix
    ../modules/shared/yazi.nix
    ../modules/shared/tmux.nix
    ../modules/shared/vim.nix
    ../modules/shared/ai.nix
    ../modules/shared/zk.nix
    ../modules/shared/gpg.nix
    ../modules/shared/kitty.nix
    ../modules/shared/mpv.nix
    ../modules/shared/discord.nix
    ../modules/shared/misc.nix
    ../modules/shared/python.nix
    ../modules/shared/jujutsu.nix
    ../modules/shared/node.nix
    ../modules/shared/go.nix
    ../modules/shared/rust.nix
    ../modules/shared/agenix.nix
    ../modules/shared/zathura.nix
    ../modules/shared/wezterm.nix
    ../modules/shared/bun.nix
    ../modules/shared/kubernetes.nix
    ../modules/shared/java.nix
    ../modules/shared/iac.nix
    ../modules/shared/unison.nix
    ../modules/shared/syncthing.nix
    ../modules/homelab/default.nix
    ../modules/homelab/immich.nix
    ../modules/homelab/ntfy.nix
    ../modules/homelab/prometheus.nix
    ../modules/homelab/vaultwarden.nix
    ../modules/homelab/caddy.nix
    ../modules/nixos/audio.nix
    ../modules/nixos/bluetooth.nix
    ../modules/nixos/ctos.nix
    ../hosts/erdnase/default.nix
    ../hosts/berry/default.nix
    ../hosts/silvana/default.nix
    ../hosts/dio/default.nix
    ../outputs/overlays.nix
    ../outputs/pkgs.nix
    ../outputs/formatter.nix
    ../outputs/devshells.nix
    ../outputs/apps.nix
    ../outputs/templates.nix
  ];

  flake.modules = let
    mkSystemBase = {
      runtimeImports,
      autoOptimiseStore,
      optimiseAutomatic,
      extraFonts,
      homePrefix,
      systemStateVersion,
      homeStateVersion,
    }: {
      config,
      pkgs,
      lib,
      inputs,
      ...
    }: {
      imports =
        [
          inputs.self.modules.generic.base
        ]
        ++ runtimeImports inputs;

      system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;

      nix = {
        enable = true;
        channel.enable = false;
        nixPath = [
          "nixpkgs=${inputs.nixpkgs}"
          "darwin=${inputs.darwin}"
          "home-manager=${inputs.home-manager}"
        ];
        package = pkgs.nix;
        settings = {
          trusted-users = ["@admin" "@wheel" "localhost"];
          experimental-features = [
            "nix-command"
            "flakes"
          ];
          auto-optimise-store = autoOptimiseStore;
          substituters = [
            "https://cache.nixos.org"
            "https://nix-community.cachix.org"
            "https://nixpkgs.cachix.org"
            "https://yazi.cachix.org"
            "https://sosumappu.cachix.org"
            "https://cache.numtide.com"
          ];
          trusted-public-keys = [
            "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
            "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
            "nixpkgs.cachix.org-1:q91R6hxbwFvDqTSDKwDAV4T5PxqXGxswD8vhONFMeOE="
            "yazi.cachix.org-1:Dcdz63NZKfvUCbDGngQDAZq6kOroIrFoyO064uvLh8k="
            "sosumappu.cachix.org-1:xt9vvdkqXA3b2/DNj+VV77aWoveHXxlHMd3H3LmYL/c="
            "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
          ];
          keep-derivations = true;
          keep-outputs = true;
        };
        gc = {
          automatic = true;
          options = "--delete-older-than 3d";
        };
        optimise.automatic = optimiseAutomatic;
        distributedBuilds = true;
        # Skip self so e.g. berry does not try to SSH `localhost@berry`
        # for its own aarch64 builds and fail with "nix_builder not
        # accessible" / "Host key verification failed".
        buildMachines = lib.filter (b: b.hostName != config.networking.hostName) [
          {
            hostName = "silvana"; # tailscale
            systems = ["x86_64-linux"];
            sshUser = "localhost";
            sshKey = "${homePrefix}/${config.my.username}/.ssh/nix_builder";
            maxJobs = 4;
            speedFactor = 2;
            supportedFeatures = ["nixos-test" "benchmark" "big-parallel"];
          }
          {
            hostName = "berry";
            systems = ["aarch64-linux"];
            sshUser = "localhost";
            sshKey = "${homePrefix}/${config.my.username}/.ssh/nix_builder";
            maxJobs = 3;
            speedFactor = 2;
            supportedFeatures = ["nixos-test" "benchmark" "big-parallel"];
          }
        ];
      };

      # fonts.packages = [pkgs.pragmatapro] ++ extraFonts pkgs;
      fonts.packages = extraFonts pkgs;

      nixpkgs = {
        config.allowUnfree = true;
        overlays = inputs.self.lib.commonOverlays;
      };

      time.timeZone = config.my.timezone;

      documentation = {
        enable = true;
        info.enable = true;
        man.enable = true;
      };

      programs.man.enable = true;

      my.user.home = "${homePrefix}/${config.my.username}";

      system.stateVersion = systemStateVersion;
      home-manager.users."${config.my.username}".home.stateVersion = homeStateVersion config;
    };
  in {
    darwin.system-base = mkSystemBase {
      runtimeImports = inputs: [
        inputs.home-manager.darwinModules.home-manager
        inputs.nix-homebrew.darwinModules.nix-homebrew
        inputs.agenix.darwinModules.default
      ];
      autoOptimiseStore = false;
      optimiseAutomatic = true;
      extraFonts = pkgs:
        with pkgs; [
          noto-fonts
          noto-fonts-cjk-sans
          fira-code
          fira-code-symbols
          dina-font
          nerd-fonts.fira-code
          nerd-fonts.droid-sans-mono
          nerd-fonts.caskaydia-cove
        ];

      homePrefix = "/Users";
      systemStateVersion = 5;
      homeStateVersion = _: "24.05";
    };

    nixos.system-base = mkSystemBase {
      runtimeImports = inputs: [
        inputs.home-manager.nixosModules.home-manager
        inputs.agenix.nixosModules.default
      ];
      autoOptimiseStore = true;
      optimiseAutomatic = false;
      homePrefix = "/home";
      extraFonts = pkgs:
        with pkgs; [
          noto-fonts
          noto-fonts-cjk-sans
          fira-code
          fira-code-symbols
          dina-font
          nerd-fonts.fira-code
          nerd-fonts.droid-sans-mono
          nerd-fonts.caskaydia-cove
        ];
      systemStateVersion = "24.05";
      homeStateVersion = config: config.system.stateVersion;
    };
  };
}
