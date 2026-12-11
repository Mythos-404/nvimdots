{
  description = "Declarative Neovim package, Home Manager module, and devShell for Mythos-404/nvimdots";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      forAllSystems = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
    in
    {
      homeManagerModules.default = ./nixos;

      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          tools = import ./nixos/tools.nix { inherit pkgs; };
          configDir = pkgs.linkFarm "nvimdots-config" [
            {
              name = "init.lua";
              path = ./init.lua;
            }
            {
              name = "lua";
              path = ./lua;
            }
            {
              name = "after";
              path = ./after;
            }
            {
              name = "plugin";
              path = ./plugin;
            }
            {
              name = "snippets";
              path = ./snippets;
            }
            {
              name = "assets";
              path = ./assets;
            }
            {
              name = "treesitter.json";
              path = ./treesitter.json;
            }
          ];
          neovimWrapped = pkgs.wrapNeovim pkgs.neovim-unwrapped {
            withNodeJs = false;
            withPython3 = true;
            withRuby = false;
            extraPython3Packages = ps: [ ps.pynvim ];
          };
        in
        {
          default = pkgs.symlinkJoin {
            name = "nvimdots";
            paths = [ neovimWrapped ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              wrapProgram $out/bin/nvim \
                --suffix PATH : ${pkgs.lib.makeBinPath tools.corePackages} \
                --set NVIMDOTS_TOOL_BACKEND system \
                --set NVIMDOTS_CONFIG_DIR ${configDir} \
                --set NVIMDOTS_NIX_PLUGINS ${tools.nativePlugins} \
                --set NVIMDOTS_NIX_PARSERS ${tools.treesitterParsers} \
                --add-flags "-u ${configDir}/init.lua"
            '';
            meta.mainProgram = "nvim";
          };
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          tools = import ./nixos/tools.nix { inherit pkgs; };
        in
        {
          default = pkgs.mkShell {
            name = "nvimdots";
            NVIMDOTS_TOOL_BACKEND = "system";
            NVIMDOTS_NIX_PLUGINS = "${tools.nativePlugins}";
            NVIMDOTS_NIX_PARSERS = "${tools.treesitterParsers}";

            packages =
              tools.corePackages
              ++ tools.defaultDevTools
              ++ (with pkgs; [
                neovim
                nodejs
                go
                rustc
                cargo
              ]);
          };
        }
      );
    };
}
