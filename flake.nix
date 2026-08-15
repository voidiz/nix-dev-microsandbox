{
  description = "nix-dev-microsandbox";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = {
    nixpkgs,
    self,
    ...
  }: let
    system = "x86_64-linux";
    pkgs = import nixpkgs {
      inherit system;
      config.allowUnfree = true; # kiro-cli
    };

    msb = pkgs.callPackage ./msb-package.nix {};

    # nix run ".#ndm-run"
    ndm-run = pkgs.writeShellScriptBin "ndm-run" ''
      export PATH="${msb}/bin:$PATH"
      ${builtins.readFile ./run-sandbox.sh}
    '';

    # nix run ".#ndm-load"
    ndm-load = pkgs.writeShellScriptBin "ndm-load" ''
      export PATH="${msb}/bin:$PATH"
      export SANDBOX_FLAKE_DIR="${self.outPath}"
      ${builtins.readFile ./load-image.sh}
    '';
  in {
    packages.${system} = {
      inherit ndm-run ndm-load msb;

      # nix build .#nix-dev-microsandbox-image
      nix-dev-microsandbox-image = import ./image.nix {inherit pkgs;};
    };

    apps.${system} = {
      # nix run ".#ndm-run" [-- cmd args...]
      ndm-run = {
        type = "app";
        program = "${ndm-run}/bin/ndm-run";
      };

      # nix run ".#ndm-load"
      ndm-load = {
        type = "app";
        program = "${ndm-load}/bin/ndm-load";
      };
    };

    devShells.${system}.default = pkgs.mkShell {
      packages = with pkgs; [
        libcap_ng
        nodejs
      ];
      shellHook = ''
        export LD_LIBRARY_PATH="${pkgs.libcap_ng}/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
      '';
    };
  };
}
