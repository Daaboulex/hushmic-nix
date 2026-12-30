{
  description = "HushMic noise suppression for PipeWire microphones and recordings";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    std = {
      url = "github:Daaboulex/nix-packaging-standard/release";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.git-hooks.follows = "git-hooks";
    };
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      imports = [ inputs.std.flakeModules.base ];
      perSystem =
        { pkgs, self', ... }:
        {
          packages.default = pkgs.callPackage ./package.nix { };
          checks.gui-starts-bare = inputs.std.lib.guiStartsBare {
            inherit pkgs;
            app = self'.packages.default;
            absent.gsettings = "it answers only where GNOME's settings are, and GNOME brings it";
          };
          checks.audio = pkgs.callPackage ./audio-test.nix { hushmic = self'.packages.default; };
        };
      flake.overlays.default = final: _prev: {
        hushmic = final.callPackage ./package.nix { };
      };
    };
}
