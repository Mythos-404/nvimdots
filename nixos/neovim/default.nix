# Home Manager module for Mythos-404/nvimdots.
#
# Philosophy:
# - Neovim's own runtime dependencies and pre-compiled native plugins/parsers are
#   provided declaratively by Nix and scoped strictly to Neovim's wrapper PATH.
# - No global compilers, no LD_LIBRARY_PATH/CPATH FHS hacks, and no shell PATH pollution.
# - Language servers, formatters, linters, and debuggers come from each project's
#   devShell (with an opt-in `withDefaultTools` switch for global fallbacks).
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.neovim.nvimdots;
  tools = import ../tools.nix { inherit pkgs lib; };
  inherit (lib.attrsets) optionalAttrs;
  inherit (lib.lists) optionals;
  inherit (lib.modules) mkIf;
  inherit (lib.options) mkEnableOption mkOption literalExpression;
  inherit (lib.types) listOf package;
in
{
  options.programs.neovim.nvimdots = {
    enable = mkEnableOption ''
      Mythos-404/nvimdots Neovim configuration.
    '';

    withDefaultTools = mkEnableOption ''
      Include the default LSP, formatter, linter, and DAP toolset inside Neovim's
      wrapped PATH. Disabled by default so project devShells remain the single source
      of truth for language toolchains.
    '';

    withImagePreview = mkEnableOption ''
      Include `imagemagick` and `ascii-image-converter` in Neovim's wrapped PATH
      for `snacks.image` and the dashboard ASCII avatar.
    '';

    extraPackages = mkOption {
      type = listOf package;
      default = [ ];
      example = literalExpression "[ pkgs.nil pkgs.nixfmt-rfc-style ]";
      description = ''
        Extra packages added strictly to Neovim's wrapped PATH (not leaked into
        `home.packages`).
      '';
    };

    bindLazyLock = mkEnableOption ''
      Bind lazy-lock.json from this repository read-only to $XDG_CONFIG_HOME/nvim.
      Mutually exclusive with `mergeLazyLock`.
    '';

    mergeLazyLock = mkEnableOption ''
      Merge the repository's lazy-lock.json with an existing mutable lockfile in
      $XDG_CONFIG_HOME/nvim on Home Manager activation (upstream entries take priority).
      Mutually exclusive with `bindLazyLock`.
    '';
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = !(cfg.bindLazyLock && cfg.mergeLazyLock);
        message = "programs.neovim.nvimdots: bindLazyLock and mergeLazyLock cannot be enabled at the same time.";
      }
    ];

    xdg.configFile = {
      "nvim/init.lua".source = ../../init.lua;
      "nvim/lua".source = ../../lua;
      "nvim/after".source = ../../after;
      "nvim/plugin".source = ../../plugin;
      "nvim/snippets".source = ../../snippets;
      "nvim/assets".source = ../../assets;
      "nvim/treesitter.json".source = ../../treesitter.json;
    }
    // optionalAttrs cfg.bindLazyLock {
      "nvim/lazy-lock.json".source = ../../lazy-lock.json;
    }
    // optionalAttrs cfg.mergeLazyLock {
      "nvim/lazy-lock.nix.json" = {
        source = ../../lazy-lock.json;
        onChange = ''
          lock="${config.xdg.configHome}/nvim/lazy-lock.json"
          src="${config.xdg.configFile."nvim/lazy-lock.nix.json".source}"
          if [ -f "$lock" ]; then
            tmp=$(${pkgs.coreutils}/bin/mktemp)
            ${lib.getExe pkgs.jq} -r -s '.[0] * .[1]' "$lock" "$src" > "$tmp" && ${pkgs.coreutils}/bin/mv "$tmp" "$lock"
          else
            ${pkgs.coreutils}/bin/install -m 644 "$src" "$lock"
          fi
        '';
      };
    };

    programs.neovim = {
      enable = true;

      withNodeJs = false;
      withPython3 = true;
      withRuby = false;

      extraPython3Packages = ps: [ ps.pynvim ];

      extraPackages =
        tools.corePackages
        ++ optionals cfg.withImagePreview tools.imagePackages
        ++ optionals cfg.withDefaultTools tools.defaultDevTools
        ++ cfg.extraPackages;

      extraWrapperArgs = [
        "--set"
        "NVIMDOTS_TOOL_BACKEND"
        "system"
        "--set"
        "NVIMDOTS_NIX_PLUGINS"
        "${tools.nativePlugins}"
        "--set"
        "NVIMDOTS_NIX_PARSERS"
        "${tools.treesitterParsers}"
      ];
    };
  };
}
