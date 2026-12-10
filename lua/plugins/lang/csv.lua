local Plugin = require("core.plugin")

return Plugin:new("hat0uma/csvview.nvim")
    :lazy(true)
    :ft("csv", "tsv")
    :cmd("CsvViewEnable", "CsvViewDisable", "CsvViewToggle")
    :opts({
        parser = {
            comments = { "#", "//" },
        },
        view = {
            display_mode = "border",
            header_lnum = true,
            sticky_header = { enabled = true },
        },
        keymaps = {
            textobject_field_inner = { "if", mode = { "o", "x" } },
            textobject_field_outer = { "af", mode = { "o", "x" } },
            jump_next_field_end = { "<Tab>", mode = { "n", "v" } },
            jump_prev_field_end = { "<S-Tab>", mode = { "n", "v" } },
            jump_next_row = { "<Enter>", mode = { "n", "v" } },
            jump_prev_row = { "<S-Enter>", mode = { "n", "v" } },
        },
    })
    :config(function(_, opts)
        local csvview = require("csvview")
        csvview.setup(opts)
        vim.api.nvim_create_autocmd("FileType", {
            group = vim.api.nvim_create_augroup("CsvViewAutoEnable", { clear = true }),
            pattern = { "csv", "tsv" },
            callback = function(ev)
                csvview.enable(ev.buf)
            end,
        })
        if vim.tbl_contains({ "csv", "tsv" }, vim.bo.filetype) then
            csvview.enable(0)
        end
    end)
