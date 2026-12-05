{
  description = "Herdr desktop app package";

  inputs.nixpkgs.url =
    "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";

  outputs = { self, nixpkgs }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          herdrApp = import ./nix/package.nix { inherit pkgs; };
        in
        {
          herdr-app = herdrApp;
          default = herdrApp;
        });
    };
}
