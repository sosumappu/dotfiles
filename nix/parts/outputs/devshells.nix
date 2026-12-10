{inputs, ...}: {
  perSystem = {
    lib,
    pkgs,
    ...
  }: {
    devShells = {
      default = pkgs.mkShell {
        name = "dotfiles";
        packages = with pkgs;
          [
            stylua
            typos
            typos-lsp
            alejandra
            inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
          ]
          ++ lib.optional stdenv.hostPlatform.isDarwin sb;
      };

      go = pkgs.mkShell {
        name = "dotfiles-go";
        packages = with pkgs; [
          go
          gopls
          go-tools
          (lib.lowPrio gotools)
          gomodifytags
          gotools
        ];
      };
    };
  };
}
