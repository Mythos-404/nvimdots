local Plugin = require("core.plugin")
local map_callback = require("keymap.bind").map_callback

-- These APIs return an operator, so let Vim apply the next motion or the selection.
local function operator(method, desc)
    return map_callback(function()
            return require("refactoring")[method]()
        end)
        :with_expr()
        :with_desc("refactor: " .. desc)
end

local function inline_function()
    -- The plugin's inline-function generator is Lua-only. gopls can inline a Go call.
    if vim.bo.filetype == "go" then
        vim.lsp.buf.code_action({ context = { only = { "refactor.inline.call" } }, apply = true })
        return ""
    end
    return require("refactoring").inline_func()
end

local function cleanup()
    return require("refactoring.debug").cleanup({ restore_view = true })
end

return Plugin:new("ThePrimeagen/refactoring.nvim")
    :enabled(vim.fn.has("nvim-0.12.5") == 1)
    :lazy(true)
    :cmd("Refactor")
    :dep(Plugin:new("lewis6991/async.nvim"):enabled(vim.async == nil))
    :lazy_keys({
        ["nx|<leader>Rf"] = operator("extract_func", "Extract function"),
        ["nx|<leader>Rt"] = operator("extract_func_to_file", "Extract function to file"),
        ["nx|<leader>Rv"] = operator("extract_var", "Extract variable"),
        ["nx|<leader>Ri"] = operator("inline_var", "Inline variable"),
        ["nx|<leader>RI"] = map_callback(inline_function):with_expr():with_desc("refactor: Inline function"),
        ["nx|<leader>Rs"] = map_callback(function()
            require("refactoring").select_refactor()
        end):with_desc("refactor: Select refactoring"),
        ["n|<leader>Rp"] = map_callback(function()
                return require("refactoring.debug").print_var({ output_location = "below" }) .. "iw"
            end)
            :with_expr()
            :with_desc("refactor: Print variable"),
        ["x|<leader>Rp"] = map_callback(function()
                return require("refactoring.debug").print_var({ output_location = "below" })
            end)
            :with_expr()
            :with_desc("refactor: Print selected variables"),
        ["n|<leader>Rc"] = map_callback(function()
            vim.cmd.normal({ "gg" .. cleanup() .. "G", bang = true })
        end):with_desc("refactor: Clean up debug prints in buffer"),
        ["x|<leader>Rc"] = map_callback(cleanup):with_expr():with_desc("refactor: Clean up selected debug prints"),
    })
