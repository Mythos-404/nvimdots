local Plugin = require("core.plugin")
local map_callback = require("keymap.bind").map_callback

local plugin = Plugin:new("mfussenegger/nvim-dap")
    :lazy(true)
    :cmd(
        "DapSetLogLevel",
        "DapShowLog",
        "DapContinue",
        "DapToggleBreakpoint",
        "DapToggleRepl",
        "DapStepOver",
        "DapStepInto",
        "DapStepOut",
        "DapTerminate"
    )
    :dep(Plugin:new("rcarriga/nvim-dap-ui")
        :dep("nvim-neotest/nvim-nio")
        :opts(require("plugins.tool.dap.ui").opts))
    :dep(Plugin:new("LiadOz/nvim-dap-repl-highlights")
        :init(function(p)
            vim.api.nvim_create_autocmd("User", {
                group = vim.api.nvim_create_augroup("nvim_dap_repl_highlights_register", { clear = true }),
                pattern = "TSUpdate",
                callback = function()
                    require("nvim-treesitter.parsers").dap_repl = {
                        install_info = {
                            path = p.dir,
                        },
                    }
                end,
            })
        end)
        :config(function()
            require("nvim-dap-repl-highlights").setup()
            -- Upstream passes nil to LanguageTree:register_cbs, which errors on newer Neovim.
            local ts_override = require("nvim-dap-repl-highlights.treesitter_override")
            local orig_get_parser = ts_override.get_parser
            ts_override.get_parser = function(bufnr, lang, opts)
                opts = opts or {}
                opts.buf_attach_cbs = opts.buf_attach_cbs or {}
                return orig_get_parser(bufnr, lang, opts)
            end
        end))
    :dep(Plugin:new("theHamsta/nvim-dap-virtual-text"):opts({
        display_callback = function(variable, _, _, _, _)
            return " " .. variable.value
        end,
    }))
    :lazy_keys({
        ["n|<F5>"] = map_callback(function()
            require("dap").continue()
        end):with_desc("debug: Run/Continue"),
        ["n|<C-F5>"] = map_callback(function()
            require("dap").terminate()
        end):with_desc("debug: Stop"),
        ["n|<F6>"] = map_callback(function()
            require("dap").toggle_breakpoint()
        end):with_desc("debug: Toggle breakpoint"),
        ["n|<F7>"] = map_callback(function()
            require("dap").step_into()
        end):with_desc("debug: Step into"),
        ["n|<F8>"] = map_callback(function()
            require("dap").step_over()
        end):with_desc("debug: Step over"),
        ["n|<C-F8>"] = map_callback(function()
            require("dap").step_out()
        end):with_desc("debug: Step out"),
        ["n|<leader>db"] = map_callback(function()
            require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))
        end):with_desc("debug: Set breakpoint with condition"),
        ["n|<leader>dc"] = map_callback(function()
            require("dap").run_to_cursor()
        end):with_desc("debug: Run to cursor"),
        ["n|<leader>dl"] = map_callback(function()
            require("dap").run_last()
        end):with_desc("debug: Run last"),
        ["n|<leader>do"] = map_callback(function()
            require("dap").repl.open()
        end):with_desc("debug: Open REPL"),
        ["n|<leader>dC"] = map_callback(function()
            require("dapui").close()
        end):with_desc("debug: Close debug UI"),
    })
    :config(require("plugins.tool.dap.setup"))

if require("core.tools").use_mason() then
    plugin:dep(Plugin:new("jay-babu/mason-nvim-dap.nvim"):dep("mason-org/mason.nvim"))
end

return plugin
