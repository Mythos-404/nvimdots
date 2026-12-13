local Plugin = require("core.plugin")
local map_callback = require("keymap.bind").map_callback

local function jump(command, desc)
    return map_callback(function()
        local ok, err = pcall(vim.cmd, vim.v.count1 .. command)
        if not ok then vim.notify(tostring(err), vim.log.levels.INFO, { title = "Quickfix" }) end
    end):with_desc("quickfix: " .. desc)
end

return Plugin:new("stevearc/quicker.nvim")
    :lazy(true)
    :ft("qf")
    :lazy_keys({
        ["n|<leader>qq"] = map_callback(function()
            require("quicker").toggle({ focus = true })
        end):with_desc("quickfix: Toggle list"),
        ["n|<leader>qL"] = map_callback(function()
            require("quicker").toggle({ loclist = true, focus = true })
        end):with_desc("quickfix: Toggle location list"),
        ["n|<leader>qn"] = jump("cnext", "Next entry"),
        ["n|<leader>qp"] = jump("cprevious", "Previous entry"),
        ["n|<leader>qh"] = map_callback(function()
            require("keymap.helpers").picker("quickfix_stack")
        end):with_desc("quickfix: Browse list history"),
        ["n|<leader>qf"] = map_callback(function()
            require("keymap.helpers").picker("quickfix")
        end):with_desc("quickfix: Search current list"),
    })
    :opts({
        -- Keep < and > available for nvim-bqf's list history.
        keys = {
            {
                "+",
                function()
                    require("quicker").expand({ before = 2, after = 2, add_to_existing = true })
                end,
                desc = "quickfix: Expand context",
            },
            {
                "-",
                function()
                    require("quicker").collapse()
                end,
                desc = "quickfix: Collapse context",
            },
        },
        edit = {
            -- Enable editing the quickfix like a normal buffer
            enabled = true,
            -- Set to true to write buffers after applying edits.
            -- Set to "unmodified" to only write unmodified buffers.
            autosave = "unmodified",
        },
        -- Keep the cursor to the right of the filename and lnum columns
        constrain_cursor = true,
        highlight = {
            -- Use treesitter highlighting
            treesitter = true,
            -- Use LSP semantic token highlighting
            lsp = true,
            -- Load the referenced buffers to apply more accurate highlights (may be slow)
            load_buffers = false,
        },
        -- Trim the leading whitespace from results
        trim_leading_whitespace = true,
    })
