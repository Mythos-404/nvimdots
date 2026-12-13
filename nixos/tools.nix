# Shared Nix definitions for flake.nix (packages / devShells) and the Home Manager module.
{
  pkgs,
  lib ? pkgs.lib,
}:
let
  vp = pkgs.vimPlugins;
  tsParsers = vp.nvim-treesitter-parsers or { };
  lazyLock = builtins.fromJSON (builtins.readFile ../lazy-lock.json);

  # Single source of truth shared with `lua/core/settings.lua`.
  treesitterLangs = builtins.fromJSON (builtins.readFile ../treesitter.json);

  # Pre-compiled native plugins mapped to their lazy.nvim directory names.
  # Filtered automatically against `lazy-lock.json` (or plugin spec existence for
  # Unix-only plugins omitted from Windows-generated lockfiles), and guarded with
  # `or null` so minor nixpkgs version skew never breaks eval.
  nativePluginSpecs = {
    "blink.cmp" = {
      pkg = vp.blink-cmp or null;
    };
    "LuaSnip" = {
      pkg = vp.luasnip or null;
    };
    "telescope-fzf-native.nvim" = {
      pkg = vp.telescope-fzf-native-nvim or null;
    };
    # Disabled on Windows (`:enabled(not is_windows)`), so check spec file directly.
    "sniprun" = {
      pkg = vp.sniprun or null;
      enabled = builtins.pathExists ../lua/plugins/tool/sniprun.lua;
    };
    "parinfer-rust" = {
      pkg = vp.parinfer-rust or null;
    };
    "codediff.nvim" = {
      pkg = vp.codediff-nvim or null;
    };
    "fzf" = {
      pkg = vp.fzf-wrapper or null;
    };
  };

  nativePluginEntries = lib.pipe nativePluginSpecs [
    (lib.filterAttrs (
      name: spec: spec.pkg != null && (spec.enabled or (lazyLock ? ${name}))
    ))
    (lib.mapAttrsToList (name: spec: {
      inherit name;
      path = spec.pkg;
    }))
  ];
in
{
  # Minimal runtime utilities scoped strictly to Neovim's wrapper PATH.
  corePackages = with pkgs; [
    git
    curl
    ripgrep
    fd
    fzf
  ];

  # Optional UI media utilities for snacks.image and dashboard ASCII avatar.
  imagePackages = with pkgs; [
    imagemagick
    ascii-image-converter
  ];

  # Optional global LSP / formatter / linter / DAP bundle.
  # Off by default in Home Manager so project devShells stay clean and authoritative.
  defaultDevTools = with pkgs; [
    # Language servers (HTML and JSON share vscode-langservers-extracted)
    bash-language-server
    clang-tools
    vscode-langservers-extracted
    lua-language-server
    basedpyright
    gopls
    rust-analyzer
    nixd

    # Formatters and linters (clang-tools also provides clang-format)
    alejandra
    shfmt
    prettierd
    gotools # goimports
    gofumpt
    ruff
    stylua
    yamlfmt
    rustfmt
    gawk
    actionlint
    shellcheck
    just

    # Debug adapters
    vscode-extensions.vadimcn.vscode-lldb.adapter
    delve
    # Isolated debugpy-adapter wrapper so we never shadow a project's python3.
    (writeShellScriptBin "debugpy-adapter" ''
      exec ${python3.withPackages (ps: [ ps.debugpy ])}/bin/python3 -m debugpy.adapter "$@"
    '')
  ];

  nativePlugins = pkgs.linkFarm "nvimdots-nix-plugins" nativePluginEntries;

  treesitterParsers = pkgs.symlinkJoin {
    name = "nvimdots-treesitter-parsers";
    paths = map (lang: tsParsers.${lang}) (builtins.filter (lang: tsParsers ? ${lang}) treesitterLangs);
  };
}
