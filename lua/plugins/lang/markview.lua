local Plugin = require("core.plugin")

local filetypes = {
    "markdown",
    "quarto",
    "rmd",
    "typst",
    "asciidoc",
    "latex",
    "yaml",
    "html",
}

return Plugin:new("OXY2DEV/markview.nvim")
    :lazy(true)
    :ft(filetypes)
    :cmd("Markview")
    :opts({
        preview = {
            enable = true,
            filetypes = filetypes,
            debounce = 100,
            modes = { "n", "no", "c" },
            hybrid_modes = { "n", "no" },
            linewise_hybrid_mode = true,
            max_buf_lines = 2000,
        },
    })
