local settings = {}

-- Set it to false if you want to use https to update plugins and treesitter parsers.
---@type boolean
settings["use_ssh"] = true

-- Set it to false if you don't use AI chat functionality.
---@type boolean
settings["use_chat"] = true

-- Set it to false if you don't use AI inline edit prediction (minuet-ai.nvim).
---@type boolean
settings["use_minuet"] = true

-- Set the language to use for AI chat response here.
--- @type string
settings["chat_lang"] = "Chinese"

-- Default secret source for AI adapters. Set this to an environment variable
-- Examples:
--   "AI_API_KEY"
-- Recommended way of setting this environment variable, e.g.:
-- export AI_API_KEY=$(rbw get --field "API key" opencode\ go)
---@type string
settings["ai_api_key"] = "AI_API_KEY"

-- Shared AI adapters for CodeCompanion and Minuet edit prediction.
-- Adapter `api_key` is optional; when omitted, `ai_api_key` is used.
---@type table<string, table>
settings["ai_adapters"] = {
    deepseek = {
        type = "builtin",
        adapter = "deepseek",
        name = "DeepSeek",
        api_key = "NVIM_DEEPSEEK_API_KEY",
        base_url = "https://api.deepseek.com",
        chat_url = "/chat/completions",
        fim_url = "/beta/completions",
        models = { "deepseek-v4-pro", "deepseek-v4-flash" },
        default_model = "deepseek-v4-flash",
        fim_model = "deepseek-chat",
    },
    minimax = {
        type = "openai-compatible",
        name = "MiniMax",
        api_key = "NVIM_MINIMAX_API_KEY",
        base_url = "https://api.minimax.cn",
        chat_url = "/v1/chat/completions",
        models = { "MiniMax-M4" },
        default_model = "MiniMax-M4",
    },
}

-- Default CodeCompanion adapter. Must be a key in `ai_adapters`.
-- The hyphenated key `codecompanion-adapter` is also accepted in user settings.
---@type string
settings["codecompanion_adapter"] = "deepseek"

-- Default Minuet edit prediction adapter. Must be a key in `ai_adapters`.
---@type string
settings["pred_adapter"] = "deepseek"

-- Set it to false if you want to turn off LSP Inlay Hints
---@type boolean
settings["lsp_inlayhints"] = true

-- Set it to false if there is no need to format on save.
---@type boolean
settings["format_on_save"] = false

-- Set it to false if the notification after formatting is annoying.
---@type boolean
settings["format_notify"] = true

-- Set the format disabled directories here, files under these dirs won't be formatted on save.
--- NOTE: Directories may contain regular expressions (grammar: vim). |regexp|
--- NOTE: Directories are automatically normalized. |vim.fs.normalize()|
---@type string[]
settings["format_disabled_dirs"] = {
    "/node_modules/",
}

-- Filetypes in this list will skip lsp formatting if rhs is true.
---@type table<string, boolean>
settings["formatter_block_list"] = {}

-- Set it to false if diagnostics underline is annoying.
---@type boolean
settings["diagnostics_underline"] = false

-- Set it to false if diagnostics virtual text is annoying.
-- If disabled, you may browse lsp diagnostics using trouble.nvim (press `gt` to toggle it).
---@type boolean
settings["diagnostics_virtual_text"] = true

-- Set it to false if diagnostics virtual lines is annoying.
-- NOTE: This entry is an alternative form to `diagnostics_virtual_text`.
---@type boolean
settings["diagnostics_virtual_lines"] = false

-- Set it to one of the values below if you want to change the visible severity level of lsp diagnostics.
-- Priority: `Error` > `Warning` > `Information` > `Hint`.
--  > e.g. if you set this option to `Warning`, only lsp warnings and errors will be shown.
-- NOTE: This entry only works when `diagnostics_virtual_text` is true.
---@type "ERROR"|"WARN"|"INFO"|"HINT"
settings["diagnostics_level"] = "HINT"

-- Set it to false if you don't use nvim to open big files.
---@type boolean
settings["load_big_files_faster"] = true

-- Change the colors of the global palette here.
-- Settings will complete their replacement at initialization.
-- Parameters will be automatically completed as you type.
-- Example: { sky = "#04A5E5" }
---@type table<string, string>
settings["palette_overwrite"] = {}

-- Set the colorscheme to use here.
-- Available values are: `catppuccin`, `catppuccin-latte`, `catppuccin-mocha`, `catppuccin-frappe`, `catppuccin-macchiato`.
---@type string
settings["colorscheme"] = "catppuccin"

-- Set it to true if your terminal has transparent background.
---@type boolean
settings["transparent_background"] = true

-- Set background color to use here.
-- Useful if you would like to use a colorscheme that has a light and dark variant like `edge`.
-- Valid values are: `dark`, `light`.
---@type "dark"|"light"
settings["background"] = "dark"

-- Set the command for handling external URLs here. The executable must be available on your $PATH.
-- This entry is IGNORED on Windows and macOS, which have their default handlers builtin.
---@type string
settings["external_browser"] = "chrome-cli open"

-- Set the search backend here.
-- `telescope` is fine for most use cases.
-- `fzf` is faster for large repos but needs the `fzf` binary in $PATH.
-- If missing, errors are expected until the binary is installed.
---@type "telescope"|"fzf"
settings["search_backend"] = "fzf"

-- Prompt position shared by telescope and fzf-lua.
-- Kept here (instead of reading telescope.config at runtime) so both backends
-- agree even when telescope has not been loaded yet.
---@type "top"|"bottom"
settings["search_prompt_position"] = "top"

-- Tool installation backend. NixOS uses the launch environment; other systems use Mason.
-- NVIMDOTS_TOOL_BACKEND overrides this setting (use "system" in non-NixOS devShells).
---@type "auto"|"system"|"mason"
settings["tool_backend"] = "auto"

-- Language servers managed by Mason on non-NixOS systems and via PATH on NixOS.
-- check the below link for all the supported LSPs:
-- https://github.com/neovim/nvim-lspconfig/tree/master/lua/lspconfig/server_configurations
---@type string[]
settings["lsp_deps"] = {
    "bashls",
    "clangd",
    "html",
    "jsonls",
    "lua_ls",
    "basedpyright",
    "gopls",
}

-- Language servers not distributed by Mason (supplied by Nix or system SDKs).
-- Configured on NixOS; enabled quietly on Mason backends only when present in PATH.
---@type string[]
settings["system_lsp_deps"] = {
    "nixd",
}

-- DAP clients to configure; installed automatically only with the Mason backend.
-- Check the below link for all supported DAPs:
-- https://github.com/jay-babu/mason-nvim-dap.nvim/blob/main/lua/mason-nvim-dap/mappings/source.lua
---@type string[]
settings["dap_deps"] = {
    "codelldb", -- C-Family
    "delve", -- Go
    "python", -- Python (debugpy)
}

-- Mason package names for external formatters and linters. System mode uses PATH.
-- awk, just and rustfmt must be supplied by the system or language toolchain.
---@type string[]
settings["formatter_deps"] = {
    "alejandra",
    "shfmt",
    "clang-format",
    "prettierd",
    "goimports",
    "gofumpt",
    "ruff",
    "stylua",
    "yamlfmt",
}
---@type string[]
settings["lint_deps"] = { "actionlint", "shellcheck" }

---Load a JSON string array from the config root (shared with Nix).
---@param filename string
---@return string[]
local function load_json_list(filename)
    local path = require("core.global").vim_path .. "/" .. filename
    local file = io.open(path, "r")
    if not file then return {} end
    local content = file:read("*a")
    file:close()
    local ok, parsed = pcall(vim.json.decode, content)
    if ok and type(parsed) == "table" then
        return parsed
    end
    return {}
end

-- Set the Treesitter parsers that will be installed during bootstrap here.
-- Shared with `nixos/tools.nix` via `treesitter.json` at the repo root.
-- Check the below link for all supported languages:
-- https://github.com/nvim-treesitter/nvim-treesitter#supported-languages
---@type string[]
settings["treesitter_deps"] = load_json_list("treesitter.json")

-- Set the options for neovim's gui clients like `neovide` and `neovim-qt` here.
-- NOTE: Currently, only the following options related to the GUI are supported. Other entries will be IGNORED.
---@type { font_name: string, font_size: number }
settings["gui_config"] = {
    font_name = "Iosevka Nerd Font",
    font_size = 13,
}

-- Set the options specific to `neovide` here.
-- NOTE: You should remove the `neovide_` prefix (with trailing underscore) from all your entries below.
-- Check the below link for all supported entries:
-- https://neovide.dev/configuration.html
---@type table<string, boolean|number|string>
settings["neovide_config"] = {
    remember_window_size = false, -- NOTE: If true, hyprland will always be in full screen state.

    refresh_rate = 150,
    cursor_vfx_mode = "pixiedust",
    no_idle = true,
    hide_mouse_when_typing = true,
    opacity = 0.8,
    normal_opacity = 0.8,
    fullscreen = false,
    cursor_animation_length = 0.03,
    cursor_trail_length = 0.05,
    cursor_antialiasing = true,
    cursor_vfx_opacity = 200.0,
    cursor_vfx_particle_lifetime = 1.4,
    cursor_vfx_particle_speed = 20.0,
    cursor_vfx_particle_density = 7.0,
}

return settings
