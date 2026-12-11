local Plugin = require("core.plugin")

return Plugin:new("altermo/ultimate-autopair.nvim")
    :lazy(true)
    :branch("v0.6")
    :on("InsertEnter", "CmdlineEnter")
    :config(function()
        require("ultimate-autopair").init({
            require("ultimate-autopair").extend_default({
                -- Avoid mapping <Space> in cmdline (<C-]><Space> breaks blink.cmp's cmdline trigger).
                space = {
                    cmap = false,
                },
                tabout = {
                    enable = true,
                    hopout = true,
                },

                { "[=[", "]=]", ft = { "lua" } },
            }),
        })
    end)
