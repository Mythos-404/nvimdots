local Plugin = require("core.plugin")
local map_callback = require("keymap.bind").map_callback
local is_windows = require("core.global").is_windows

return Plugin:new("L3MON4D3/LuaSnip")
    :lazy(true)
    :build(not is_windows and "make install_jsregexp" or false)
    :lazy_keys({
        ["is|<C-e>"] = map_callback(function()
            local ls = require("luasnip")
            if ls.choice_active() then ls.change_choice(1) end
        end):with_desc("snippet: Next choice"),
    })
    :config(function()
        local ls = require("luasnip")
        local types = require("luasnip.util.types")

        ls.config.set_config({
            history = true,
            enable_autosnippets = true,
            update_events = "TextChanged,TextChangedI",
            delete_check_events = "TextChanged,InsertLeave",
            store_selection_keys = "<Tab>",
            ext_opts = {
                [types.insertNode] = {
                    unvisited = {
                        virt_text = { { "|", "Conceal" } },
                        virt_text_pos = "inline",
                    },
                },
                [types.exitNode] = {
                    unvisited = {
                        virt_text = { { "|", "Conceal" } },
                        virt_text_pos = "inline",
                    },
                },
                [types.choiceNode] = {
                    active = {
                        virt_text = { { "●", "DiagnosticWarn" } },
                        priority = 0,
                    },
                },
            },
            snip_env = {
                tsp = require("luasnip.extras.treesitter_postfix").treesitter_postfix,
                dl = require("luasnip.extras").dynamic_lambda,
            },
        })

        local snippet_path = require("core.global").vim_path .. "/snippets"
        local loader_opts = {
            paths = { snippet_path },
            fs_event_providers = {
                autocmd = true,
                libuv = true,
            },
        }
        require("luasnip.loaders.from_lua").lazy_load(loader_opts)
        require("luasnip.loaders.from_snipmate").lazy_load(loader_opts)
    end)
