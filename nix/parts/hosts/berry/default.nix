{inputs, ...}: let
  host = inputs.self.lib.mkNixos "aarch64-linux" "berry";

  hostConfiguration = {
    pkgs,
    inputs,
    config,
    ...
  }: {
    imports = [
      ./hardware-configuration.nix
    ];

    boot = {
      loader = {
        grub.enable = false;
        systemd-boot.enable = true;
        generic-extlinux-compatible.enable = false;
        efi.canTouchEfiVariables = false;
      };
    };

    my = {
      username = "localhost";
      # my.email and modules.mail.accounts live in the `private` flake
      # input (see ./private/README.md at the repo root).

      user = {
        isNormalUser = true;
        extraGroups = ["wheel" "networkmanager" "docker"];
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOF1uj9DgHdyYxOezFk2GhrgdFR8DWoXXVr/O2g2CMfG"
        ];
      };

      modules = {
        caddy = {
          lanDomain = "berry.home";
          domain = "tail0fd3d1.ts.net";
          services = let
            common = ''
              tls {
              	 get_certificate tailscale
                     }
                     encode zstd gzip
                     header +X-Robots-Tag "noindex"
            '';
            mkService = upstream: {
              inherit upstream;
              extraConfig = common;
            };
          in {
            vault = mkService "http://127.0.0.1:${toString config.my.modules.vaultwarden.port}";
            immich = mkService "http://127.0.0.1:${toString config.my.modules.immich.port}";
            ntfy = mkService "http://127.0.0.1:${toString config.my.modules.ntfy.port}";
            prometheus = mkService "http://127.0.0.1:${toString config.my.modules.prometheus.port}";
            alertmanager = mkService "http://127.0.0.1:${toString config.my.modules.prometheus.alertmanager.port}";
          };
        };

        vaultwarden = {
          domain = "vault.tail0fd3d1.ts.net";
        };

        immich = {
          mediaLocation = "/data/immich";
          settings = {
            newVersionCheck.enabled = false;
            trash = {
              enabled = true;
              days = 30;
            };
            storageTemplate = {
              enabled = true;
              template = "{{y}}/{{MM}}/{{filename}}";
            };
            machineLearning = {
              urls = ["http://192.168.50.1:3003"];
            };
          };
        };

        ntfy = {
          baseUrl = "https://ntfy.tail0fd3d1.ts.net";
        };

        prometheus = {
          retentionTime = "30d";
        };

        syncthing = {
          peers = ["erdnase"];
          folders = {
            code = {
              path = "~/code";
              devices = ["erdnase"];
              type = "sendreceive";
            };
            sync = {
              path = "~/sync";
              devices = ["erdnase"];
              type = "sendreceive";
            };
          };
        };
      };
    };

    # Rust-heavy derivations (vaultwarden, immich-machine-learning, etc.)
    # exhaust the 8 GB of RAM on this host when `nix` builds several at once
    # or lets a single rustc fan out to all four cores. There is no disk
    # swap on this installation, so an OOM kill is a hard failure. Cap
    # parallelism and back it with compressed in-memory swap so builds that
    # do spill complete instead of being killed.
    nix.settings = {
      max-jobs = 1;
      cores = 2;
    };

    zramSwap = {
      enable = true;
      algorithm = "zstd";
      memoryPercent = 50;
    };

    services.samba = {
      enable = true;
      openFirewall = true;
      settings = {
        "mirror" = {
          "path" = "/data/shared";
          "browseable" = "yes";
          "read only" = "no";
          "guest ok" = "no";
          "create mask" = "0644";
          "directory mask" = "0755";
          "force user" = "localhost";
        };
      };
    };

    systemd.tmpfiles.rules = [
      "d /data/shared 0770 localhost users - -"
    ];

    services.restic.backups = let
      common = {
        repository = "s3:s3.eu-central-003.backblazeb2.com/berry-backups";
        passwordFile = "/etc/secrets/restic-password";
        environmentFile = "/etc/secrets/restic-env";
        pruneOpts = ["--keep-daily 7" "--keep-weekly 5" "--keep-monthly 12" "--keep-yearly 3"];
      };
    in {
      vaultwarden =
        common
        // {
          paths = ["/var/lib/bitwarden_rs"];
          backupPrepareCommand = "systemctl start vaultwarden-wal-flush || true";
          timerConfig = {
            OnCalendar = "03:00";
            Persistent = true;
          };
        };
      immich =
        common
        // {
          paths = ["/data/immich/backups"];
          timerConfig = {
            OnCalendar = "04:00";
            Persistent = true;
          };
        };
    };

    age.secrets.cloudflared-berry = {
      file = ../../../secrets/cloudflared.json.age;
      mode = "600";
    };

    networking = {
      hostName = "berry";
      wireless = {
        enable = true;
        secretsFile = "/etc/secrets/wifi.conf";
        networks = {
          "Almond wifi 2" = {
            pskRaw = "ext:psk_home";
            priority = 5;
          };
          "Freelocos" = {
            pskRaw = "ext:psk_home_free";
            priority = 10;
          };
        };
      };
      networkmanager.enable = false;
      interfaces.wlan0 = {
        useDHCP = false;
        ipv4.addresses = [
          {
            address = "192.168.1.63";
            prefixLength = 24;
          }
        ];
      };
      interfaces.end0 = {
        useDHCP = false;
        ipv4.addresses = [
          {
            address = "192.168.50.2";
            prefixLength = 24;
          }
        ];
      };
      defaultGateway = "192.168.1.254";
      nameservers = ["1.1.1.1"];
    };

    # enable fast upload on mac for immich
    networking.firewall.interfaces.end0.allowedTCPPorts = [2283];

    i18n = {
      defaultLocale = "en_US.UTF-8";
      extraLocaleSettings = {LC_TIME = "en_GB.UTF-8";};
    };

    services = {
      openssh = {
        enable = true;
        settings.PasswordAuthentication = false;
      };
      tailscale.enable = true;

      cloudflared = {
        enable = true;
        tunnels."f021ef4e-6386-450a-864e-f54e8c1ab427" = {
          credentialsFile = config.age.secrets.cloudflared-berry.path;
          "warp-routing".enabled = true;
          ingress."berry" = "ssh://localhost:22";
          default = "http_status:404";
        };
      };

      avahi = {
        enable = true;
        nssmdns4 = true;
        settings.publish = {
          "disable-publishing" = false;
          "publish-addresses" = true;
        };
      };
    };

    environment.systemPackages = with pkgs; [
      bitwarden-cli
      graphviz
      mermaid-cli
      git-filter-repo
      git-lfs
      git-sizer
      httpstat
      lazydocker
      llm-agents.pi
      entr
    ];

    environment.shellAliases.l = pkgs.lib.mkForce null;

    programs = {
      gnupg.agent = {pinentryPackage = pkgs.pinentry-curses;};
      less.enable = true;
      mosh.enable = true;
      npm.enable = true;
    };
  };

  systemImports = [
    inputs.nixos-hardware.nixosModules.raspberry-pi-4
    (inputs.self.lib.mkFeatureModule "nixos" {
      features = [
        "system-base"
        "shell"
        "git"
        "jujutsu"
        "ssh"
        "bat"
        "tex"
        # "yazi"
        "ripgrep"
        "tmux"
        "misc"
        "quarto"
        "rex"
        "tex"
        "node"
        "go"
        # "rust"
        "python"
        "agenix"
        "vim"
        "ai"
        "gpg"
        "mail"
        "zk"
        "bun"
        "homelab"
        "syncthing"
      ];
    })
    hostConfiguration
  ];
in {
  flake.modules.nixos.berry = {
    imports = systemImports;
  };

  flake.nixosConfigurations = host;
}
