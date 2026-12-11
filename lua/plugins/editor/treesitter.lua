local Plugin = require("core.plugin")
local map_cmd = require("keymap.bind").map_cmd

local has_nix_parsers = vim.env.NVIMDOTS_NIX_PARSERS ~= nil and vim.env.NVIMDOTS_NIX_PARSERS ~= ""

return {
    Plugin:new("nvim-treesitter/nvim-treesitter")
        :lazy(false)
        :branch("main")
        :build(not has_nix_parsers and function()
            if #vim.api.nvim_list_uis() > 0 then
                vim.api.nvim_command([[TSUpdate]])
            end
        end or false)
        :config(function(_, opts)
            vim.schedule(function()
                vim.api.nvim_set_option_value("indentexpr", "v:lua.require'nvim-treesitter'.indentexpr()", {})

                local ts = require("nvim-treesitter")
                ts.setup(opts or {})

                if has_nix_parsers then return end

                local installed = {}
                for _, lang in ipairs(ts.get_installed()) do
                    installed[lang] = true
                end
                local missing = vim.tbl_filter(function(lang)
                    if installed[lang] then return false end
                    return #vim.api.nvim_get_runtime_file("parser/" .. lang .. ".*", false) == 0
                end, require("core.settings").treesitter_deps)
                if #missing > 0 then
                    ts.install(missing)
                end
            end)
        end),

    Plugin:new("nvim-treesitter/nvim-treesitter-textobjects")
        :lazy(true)
        :on("BufReadPost", "BufNewFile"),

    Plugin:new("danymat/neogen")
        :lazy(true)
        :cmd("Neogen")
        :opts({
            enabled = true,
            snippet_engine = "luasnip",
            languages = {
                python = {
                    template = {
                        annotation_convention = "reST",
                    },
                },
            },
        })
        :lazy_keys({
            ["n|gcd"] = map_cmd("<Cmd>lua require('neogen').generate()<CR>")
                :with_desc("editor: Add documentation comments"),
        }),

    Plugin:new("andymass/vim-matchup")
        :lazy(true)
        :on("BufReadPost", "BufNewFile")
        :init(function()
            vim.g.matchup_transmute_enabled = 1
            vim.g.matchup_surround_enabled = 1
            vim.g.matchup_matchparen_offscreen = { method = "popup" }
        end),

    Plugin:new("windwp/nvim-ts-autotag")
        :lazy(true)
        :ft("html", "javascript", "javascriptreact", "typescriptreact", "vue", "xml")
        :opts({
            opts = {
                enable_close = true,          -- Auto close tags
                enable_rename = true,         -- Auto rename pairs of tags
                enable_close_on_slash = true, -- Auto close on trailing </
            },
            filetypes = {
                "html",
                "javascript",
                "javascriptreact",
                "typescriptreact",
                "vue",
                "xml",
            },
        }),

    Plugin:new("hiphish/rainbow-delimiters.nvim")
        :lazy(true)
        :on("BufReadPost", "BufNewFile")
        :init(function()
            ---@param threshold number @Use global strategy if nr of lines exceeds this value
            local function init_strategy(threshold)
                return function()
                    -- Disable on very large files
                    local line_count = vim.api.nvim_buf_line_count(0)
                    if line_count > 15000 then return nil end

                    -- Disable on parser error
                    local errors = 200
                    vim.treesitter.get_parser():for_each_tree(function(lt)
                        if lt:root():has_error() and errors >= 0 then errors = errors - 1 end
                    end)
                    if errors < 0 then return nil end

                    return line_count > threshold and require("rainbow-delimiters").strategy["global"]
                        or require("rainbow-delimiters").strategy["local"]
                end
            end

            vim.g.rainbow_delimiters = {
                strategy = {
                    [""] = init_strategy(500),
                    c = init_strategy(200),
                    cpp = init_strategy(200),
                    lua = init_strategy(500),
                    vimdoc = init_strategy(300),
                    vim = init_strategy(300),
                },
                query = {
                    [""] = "rainbow-delimiters",
                    latex = "rainbow-blocks",
                    javascript = "rainbow-delimiters-react",
                },
                highlight = {
                    "RainbowDelimiterRed",
                    "RainbowDelimiterOrange",
                    "RainbowDelimiterYellow",
                    "RainbowDelimiterGreen",
                    "RainbowDelimiterBlue",
                    "RainbowDelimiterCyan",
                    "RainbowDelimiterViolet",
                },
                blacklist = {
                    "comment",
                    "zig",
                },
            }
        end),

    Plugin:new("brenoprata10/nvim-highlight-colors")
        :lazy(true)
        :on("BufReadPost", "BufNewFile")
        :opts({
            render = "background",
            enable_hex = true,
            enable_short_hex = true,
            enable_rgb = true,
            enable_hsl = true,
            enable_var_usage = true,
            enable_named_colors = false,
            enable_tailwind = false,
            -- Exclude filetypes or buftypes from highlighting
            exclude_filetypes = {
                "alpha",
                "bigfile",
                "dap-repl",
                "fugitive",
                "git",
                "notify",
                "NvimTree",
                "Outline",
                "TelescopePrompt",
                "toggleterm",
                "snacks_dashboard",
                "snacks_terminal",
                "undotree",
            },
            exclude_buftypes = {
                "nofile",
                "prompt",
                "terminal",
            },
        }),

    Plugin:new("nvim-treesitter/nvim-treesitter-context")
        :lazy(true)
        :on("BufReadPost", "BufNewFile")
        :opts({
            enable = true,
            line_numbers = true,
            max_lines = 3,
            min_window_height = 0,
            multiline_threshold = 20,
            trim_scope = "outer",
            mode = "cursor",
            zindex = 50,
        }),

    Plugin:new("JoosepAlviste/nvim-ts-context-commentstring")
        :lazy(true)
        :on("BufReadPost", "BufNewFile")
        :config(function()
            vim.g.skip_ts_context_commentstring_module = true
            require("ts_context_commentstring").setup({
                -- Whether to update the `commentstring` on the `CursorHold` autocmd
                enable_autocmd = false,
            })
        end),
}
