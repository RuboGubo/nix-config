{
  description = "RuboGubo's Clan";
  inputs = {
    nixpkgs.follows = "clan-core/nixpkgs";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    # Working alternative recommended in nixpkgs PR #436278.
    kakaotalk = {
      url = "github:aanhlongg/kakaotalk-nix/mkwindowsapp";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    clan-core.url = "https://git.clan.lol/clan/clan-core/archive/main.tar.gz";
    clan-core.inputs.flake-parts.follows = "flake-parts";

    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "clan-core/nixpkgs";

    import-tree.url = "github:vic/import-tree";

    aspects = {
      url = "gitlab:rubogubo/aspects";
      inputs.flake-parts.follows = "flake-parts";
      inputs.nixpkgs-lib.follows = "clan-core/nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "clan-core/nixpkgs";
    };

    arion.url = "github:hercules-ci/arion";
    arion.inputs.nixpkgs.follows = "clan-core/nixpkgs";

    nix-flatpak.url = "github:gmodena/nix-flatpak";

    treefmt-nix.url = "github:numtide/treefmt-nix";
    treefmt-nix.inputs.nixpkgs.follows = "clan-core/nixpkgs";

    primes = {
      url = "git+https://gitlab.com/client-projects19/public-projects/primesrust.git";
      inputs.nixpkgs.follows = "clan-core/nixpkgs";
    };

    personal-website = {
      url = "git+ssh://git@gitlab.com/RuboGubo/personal-website.git";
      inputs.nixpkgs.follows = "clan-core/nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };

    sticks-and-stones = {
      url = "git+ssh://git@gitlab.com/RuboGubo/sticks-and-stones.git";
      # Match the app's lockfile for dioxus-cli cargoHash support and LLVM 18.
      inputs.nixpkgs.url = "github:NixOS/nixpkgs/f13cc2263db2091fb4650f8029eb334455cbde33";
      inputs.flake-parts.follows = "flake-parts";
    };

    # valentines = {
    #   url = "git+ssh://git@gitlab.com/RuboGubo/valentines.git";
    #   # inputs.nixpkgs.follows = "clan-core/nixpkgs";
    #   inputs.flake-parts.follows = "flake-parts";
    # };
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        inputs.aspects.flakeModules.default
        (inputs.aspects.lib.mkTree ./aspect-modules)
        ./clan.nix
        ./devshells.nix
        inputs.flake-parts.flakeModules.modules
        inputs.treefmt-nix.flakeModule
      ];
      systems = [
        "x86_64-linux"
      ];
      perSystem =
        { pkgs, system, ... }:
        {
          packages.yonsei-vpn = pkgs.callPackage ./aspect-modules/_packages/secuway-vpn.nix { };

          # _module.args.pkgs-unstable = import inputs.nixpkgs-unstable {
          #   inherit system;
          #   config.allowUnfree = true;
          # };

          treefmt = {
            programs.nixfmt.enable = true;
          };
        };
    };
}
