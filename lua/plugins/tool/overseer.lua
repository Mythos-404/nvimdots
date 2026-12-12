local Plugin = require("core.plugin")

local map_cmd = require("keymap.bind").map_cmd
local map_callback = require("keymap.bind").map_callback

return Plugin:new("stevearc/overseer.nvim")
    :lazy(true)
    :cmd("OverseerOpen", "OverseerClose", "OverseerToggle", "OverseerRun", "OverseerShell", "OverseerTaskAction")
    :opts({ dap = false })
    :lazy_keys({
        ["n|<leader>ow"] = map_cmd("<Cmd>OverseerToggle<CR>"):with_desc("overseer: Task list"),
        ["n|<leader>oo"] = map_cmd("<Cmd>OverseerRun<CR>"):with_desc("overseer: Run task"),
        ["n|<leader>oq"] = map_callback(function()
            local overseer = require("overseer")
            local task = overseer.list_tasks()[1]
            if task then
                overseer.run_action(task)
            else
                vim.notify("No tasks found", vim.log.levels.INFO)
            end
        end):with_desc("overseer: Action recent task"),
        ["n|<leader>oi"] = map_cmd("<Cmd>checkhealth overseer<CR>"):with_desc("overseer: Overseer Info"),
        ["n|<leader>ob"] = map_cmd("<Cmd>OverseerShell!<CR>"):with_desc("overseer: Task builder"),
        ["n|<leader>ot"] = map_cmd("<Cmd>OverseerTaskAction<CR>"):with_desc("overseer: Task action"),
        ["n|<leader>oc"] = map_callback(function()
            require("overseer").clear_task_cache()
        end):with_desc("overseer: Clear cache"),
    })
