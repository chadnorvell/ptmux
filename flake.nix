{
  description = "Persistent local and remote tmux sessions";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };
      in
      {
        packages.default = pkgs.stdenvNoCC.mkDerivation {
          pname = "ptmux";
          version = "0.1.0";
          src = ./.;

          nativeBuildInputs = [ pkgs.makeWrapper ];

          dontBuild = true;

          installPhase = ''
            runHook preInstall

            install -Dm755 ptmux-connect.sh "$out/libexec/ptmux/ptmux"
            install -Dm644 ptmux-attach.sh "$out/libexec/ptmux/ptmux-attach.sh"
            patchShebangs "$out/libexec/ptmux/ptmux"

            makeWrapper "$out/libexec/ptmux/ptmux" "$out/bin/ptmux" \
              --prefix PATH : ${pkgs.lib.makeBinPath [
                pkgs.bash
                pkgs.coreutils
                pkgs.openssh
                pkgs.tmux
              ]}

            runHook postInstall
          '';

          meta = {
            description = "Attach to persistent tmux sessions locally or over SSH";
            mainProgram = "ptmux";
            platforms = pkgs.lib.platforms.unix;
          };
        };

        devShells.default = pkgs.mkShell {
          packages = [
            pkgs.shellcheck
            pkgs.tmux
          ];
        };

        apps.default = (flake-utils.lib.mkApp {
          drv = self.packages.${system}.default;
        }) // {
          meta.description = "Attach to a persistent tmux session";
        };
      }) // {
        nixosModules.default = { config, lib, pkgs, ... }:
          let
            cfg = config.programs.ptmux;
          in
          {
            options.programs.ptmux = {
              enable = lib.mkEnableOption "ptmux persistent tmux session helper";

              package = lib.mkOption {
                type = lib.types.package;
                default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
                defaultText = lib.literalExpression "inputs.ptmux.packages.\${pkgs.stdenv.hostPlatform.system}.default";
                description = "The ptmux package to install.";
              };
            };

            config = lib.mkIf cfg.enable {
              environment.systemPackages = [ cfg.package ];
            };
          };

        darwinModules.default = self.nixosModules.default;
      };
}
