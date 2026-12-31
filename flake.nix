{
  description = "Redtide private media server and player";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      tools = import ./devenv.nix {
        inherit pkgs;
        inherit (pkgs) lib;
      };
      redtide = pkgs.callPackage ./nix/package.nix { inherit tools; };
    in
    {
      packages.${system} = {
        inherit redtide;
        default = redtide;
        image = pkgs.callPackage ./nix/docker.nix { inherit redtide; };
      };

      devShells.${system}.default = pkgs.mkShell {
        inherit (tools) env packages;
      };

      apps.${system}.server = {
        type = "app";
        program = "${redtide}/bin/redtide-server";
        meta.description = "Redtide library server and account management";
      };

      checks.${system}.service = pkgs.callPackage ./nix/check.nix { inherit redtide; };
      nixosModules.default = import ./nix/module.nix self;
      homeManagerModules.default = import ./nix/home.nix self;
    };
}
