{inputs, ...}: {
  flake.overlays.default = final: prev:
    {
      pragmatapro = prev.callPackage ../../pkgs/pragmatapro.nix {};
      hcron = prev.callPackage ../../pkgs/hcron.nix {};
      kubesess = prev.callPackage ../../pkgs/kubesess.nix {};

      zh = prev.callPackage ../../pkgs/zh/zh.nix {};
      mx = prev.callPackage ../../pkgs/mx/mx.nix {};

      # markdown-oxide walks the vault without following symlinks, so notes
      # in a folder linked into the vault are never indexed.
      # https://github.com/Feel-ix-343/markdown-oxide/pull/522
      # Patch disabled: the added test references `test_settings` which no
      # longer exists in 0.25.10's test module, breaking `cargo test`.
      # Restore once the PR lands or the test hunk is updated.
      # markdown-oxide = prev.markdown-oxide.overrideAttrs (old: {
      #   patches = (old.patches or []) ++ [../../pkgs/markdown-oxide-follow-symlinks.patch];
      # });

      # `zk index` walks the notebook without following symlinks, so notes in
      # a folder linked into the notebook are never indexed.
      # https://github.com/zk-org/zk/pull/769
      # Patch disabled: upstream walk.go diverged, hunks no longer apply.
      # Restore once the PR lands or the patch is regenerated.
      # zk = prev.zk.overrideAttrs (old: {
      #   patches = (old.patches or []) ++ [../../pkgs/zk-follow-symlinks.patch];
      # });

      # The cargo setup hook exports RUSTONIG_SYSTEM_LIBONIG=1 by default, but
      # the yazi flake's recipe declares no oniguruma, so onig_sys fails to
      # find it. Opt out to keep the vendored build until upstream adds it.
      # The wrapper must be rebuilt too, because the yazi flake builds it from
      # its own packages and ignores an overlaid yazi-unwrapped.
      yazi = prev.yazi.override {
        yazi-unwrapped = prev.yazi-unwrapped.overrideAttrs {dontCargoUseSystemLibs = true;};
      };

      pure-prompt = prev.pure-prompt.overrideAttrs (old: {
        patches = (old.patches or []) ++ [../../patches/pure.patch];
      });

      zsh-history-substring-search = prev.zsh-history-substring-search.overrideAttrs (_: {
        version = "latest";
        src = inputs.zsh-history-substring-search;
      });

      zsh-completions = prev.zsh-completions.overrideAttrs (_: {
        version = "latest";
        src = inputs.zsh-completions;
      });

      llm-agents = inputs.llm-agents.packages.${prev.stdenv.hostPlatform.system};

      inherit (inputs.gh-gfm-preview.packages.${prev.stdenv.hostPlatform.system}) gh-gfm-preview;
      inherit (inputs.git-wt.packages.${prev.stdenv.hostPlatform.system}) git-wt;
      inherit (inputs.ccpeek.packages.${prev.stdenv.hostPlatform.system}) ccpeek;
      atuin = inputs.atuin.packages.${prev.stdenv.hostPlatform.system}.default;
      rex = inputs.rex.packages.${prev.stdenv.hostPlatform.system}.default;
    }
    // prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
      sb = prev.callPackage ../../pkgs/sb.nix {};

      # aerc 0.22.0 dropped fsevents.FileEvents (to fix vsplit rerendering)
      # but its watch loop still filters on file-level Item* flags, which
      # directory-granularity events never carry. Every event is dropped, so
      # the maildir view goes stale until restart. Forward directory events
      # so the workers rescan. https://todo.sr.ht/~rjarry/aerc
      aerc = prev.aerc.overrideAttrs (old: {
        patches = (old.patches or []) ++ [../../pkgs/aerc-darwin-fsevents.patch];
      });
    };
}
