{
  description = "NixithOS (NixOS on s6) live ISO for the ThinkPad W520: niri + DMS";

  inputs = {
    # Same nixpkgs revision as the NixithOS tree this flake is pinned to.
    nixpkgs.url = "github:NixOS/nixpkgs/dd3cfcafd3168dacca0c76edcb40f60247041ade";

    nixithos = {
      url = "github:YoungEscapist/nixithos/f8a34cae90101580fb41d68bf4f6fd4fb8e7d8d7";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixithos,
      ...
    }:
    let
      system = "x86_64-linux";

      w520 = nixithos.lib.system {
        specialArgs = {
          nixithosSrc = nixithos.outPath;
        };
        modules = [ ./iso.nix ];
      };
    in
    {
      nixithosConfigurations.w520 = w520;

      packages.${system} = {
        iso = w520.config.system.build.isoImage;
        default = self.packages.${system}.iso;
      };
    };
}
