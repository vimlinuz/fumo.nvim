{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/23bf3288d87fd6d46b0f2ef6e7050b770839f5d6";
    treefmt-nix.url = "github:numtide/treefmt-nix";
    treefmt-nix.inputs.nixpkgs.follows = "nixpkgs";
  };
  outputs =
    {
      self,
      nixpkgs,
      treefmt-nix,
    }:
    let
      lint =
        pkgs:
        pkgs.writeShellApplication {
          name = "fumo-lint";
          runtimeInputs = with pkgs; [
            luaPackages.luacheck
            statix
            deadnix
            cppcheck
          ];
          text = ''
            luacheck --config .luacheckrc -q lua scripts tests
            statix check flake.nix
            statix check treefmt.nix
            deadnix --fail flake.nix treefmt.nix
            cppcheck --enable=warning,performance,portability --error-exitcode=1 native
          '';
        };
      each =
        f:
        nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ] (
          system:
          let
            pkgs = nixpkgs.legacyPackages.${system};
            fmt = treefmt-nix.lib.evalModule pkgs ./treefmt.nix;
          in
          f pkgs fmt
        );
    in
    {
      packages = each (
        pkgs: _:
        pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
          fumo-x11 =
            pkgs.runCommandCC "fumo-x11"
              {
                buildInputs = with pkgs; [
                  libx11
                  libxext
                  libpng
                ];
              }
              ''
                mkdir -p $out/bin
                $CC -Wall -Wextra -O2 ${./native/fumo-x11.c} -o $out/bin/fumo-x11 -lX11 -lXext -lpng
              '';
        }
      );
      devShells = each (
        pkgs: fmt: {
          default = pkgs.mkShell {
            inputsFrom = [ fmt.config.build.devShell ];
            packages = with pkgs; [
              git
              (lint pkgs)
              imagemagick
              neovim
              skills
            ];
          };
        }
      );
      formatter = each (_: fmt: fmt.config.build.wrapper);
      checks = each (
        pkgs: fmt: {
          formatting = fmt.config.build.check self;
          lint = pkgs.runCommand "fumo-lint-check" { } ''
            cd ${self}
            ${lint pkgs}/bin/fumo-lint
            touch "$out"
          '';
        }
      );
    };
}
