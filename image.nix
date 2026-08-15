{pkgs}: let
  # Subset of NixOS `environment.corePackages`
  # (nixos/modules/config/system-path.nix)
  commonUtils = with pkgs; [
    gnugrep
    gnused
    gawk
    findutils
    diffutils
    gnupatch
    gnutar
    gzip
    bzip2
    xz
    zstd
    util-linux
    time
    iptables # needed by dockerd
    nftables # needed by dockerd
  ];

  packages = with pkgs;
    [
      nix
      docker

      curl
      git
      jq

      neovim
      less
      fd
      ripgrep
      procps
      unzip
      which
      htop

      uv
      nodejs
      python3

      pi-coding-agent
      kiro-cli

      bash-completion
    ]
    ++ commonUtils;

  rootEnv = pkgs.buildEnv {
    name = "sandbox-root";
    paths =
      [
        pkgs.bashInteractive
        pkgs.cacert
        pkgs.coreutils-full
        pkgs.fakeNss
        pkgs.nix
      ]
      ++ packages;
    pathsToLink = ["/bin" "/etc" "/var"];
    ignoreCollisions = true;
  };

  homeFiles = pkgs.runCommand "sandbox-home" {} ''
    mkdir -p $out/root
    cp -r ${./sandbox-home}/. $out/root/
  '';
in
  pkgs.dockerTools.buildImage {
    name = "nix-dev-microsandbox-image";
    tag = "latest";

    copyToRoot = [
      rootEnv
      homeFiles
    ];

    extraCommands = ''
      mkdir -p tmp usr/lib
      chmod 1777 tmp
      ln -s /bin usr/bin
      printf '%s\n' \
        'NAME="nix-dev-microsandbox"' \
        'ID=microsandbox' \
        'PRETTY_NAME="nix-dev-microsandbox"' \
        > usr/lib/os-release
    '';

    config = {
      User = "0";
      WorkingDir = "/root";
      Env = [
        "HOME=/root"
        "USER=root"
        "LOGNAME=root"
        "NIX_REMOTE=local"
        "NIX_SSL_CERT_FILE=/etc/ssl/certs/ca-bundle.crt"
        "PATH=/bin:/usr/bin"
      ];
      EntryPoint = ["/root/entrypoint.sh"];
      Cmd = ["/bin/bash"];
    };

    created = "now";
  }
