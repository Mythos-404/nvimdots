local Plugin = require("core.plugin")
local map_cr = require("keymap.bind").map_cr

return Plugin:new("esmuellert/codediff.nvim")
    :lazy(true)
    :cmd("CodeDiff")
    :opts({
        diff = {
            layout = "side_by_side",
        },
        keymaps = {
            view = {
                quit = "q",
            },
        },
    })
    :lazy_keys({
        ["n|<leader>gd"] = map_cr("CodeDiff"):with_desc("git: Show diff"),
        ["n|<leader>gD"] = map_cr("CodeDiff history"):with_desc("git: Show diff history"),
    })
