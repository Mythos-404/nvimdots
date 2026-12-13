local event = {}

---@param group string
---@param opts table
local function autocmd(group, opts)
    local ev = opts.event
    opts.event = nil
    local clear = opts.clear
    if clear == nil then clear = true end
    opts.clear = nil
    opts.group = vim.api.nvim_create_augroup(group, { clear = clear })
    vim.api.nvim_create_autocmd(ev, opts)
end

local function is_special_ui_ft()
    local ft = vim.bo.filetype
    return ft == "snacks_dashboard" or ft:match("^dashboard") or ft:match("^clap_") or vim.wo.previewwindow
end

-- Wait for the first idle editing buffer. Directory browsers and pickers can
-- receive many CursorHold events before a file is opened.
autocmd("FileIdle", {
    event = { "CursorHold", "CursorHoldI" },
    callback = function(ev)
        local buf = vim.bo[ev.buf]
        if buf.buftype ~= "" or not buf.buflisted or not buf.modifiable or is_special_ui_ft() then return end
        if vim.api.nvim_buf_get_name(ev.buf) == "" and not buf.modified then return end

        vim.api.nvim_del_autocmd(ev.id)
        vim.api.nvim_exec_autocmds("User", { pattern = "FileIdle", modeline = false })
    end,
})

-- LSP Inlay Hints
autocmd("LspInlayHints", {
    event = "LspAttach",
    callback = function(ev)
        local inlayhints_enabled = require("core.settings").lsp_inlayhints
        local client = vim.lsp.get_client_by_id(ev.data.client_id)
        if client and client.server_capabilities.inlayHintProvider ~= nil then
            vim.lsp.inlay_hint.enable(inlayhints_enabled == true, { bufnr = ev.buf })
        end
    end,
})

-- auto close some filetype with <q>
autocmd("QuickClose", {
    event = "FileType",
    pattern = {
        "qf",
        "help",
        "man",
        "notify",
        "nofile",
        "lspinfo",
        "terminal",
        "prompt",
        "toggleterm",
        "copilot",
        "startuptime",
        "tsplayground",
        "PlenaryTestPopup",
    },
    callback = function(ev)
        vim.bo[ev.buf].buflisted = false
        vim.keymap.set("n", "q", "<Cmd>close<CR>", { buffer = ev.buf, silent = true })
    end,
})

autocmd("KeepYankPosition", {
    event = "ModeChanged",
    pattern = { "V:n", "n:V", "v:n", "n:v" },
    callback = function(ev)
        local match = ev.match
        if vim.tbl_contains({ "n:V", "n:v" }, match) then
            vim.b.user_yank_last_pos = vim.api.nvim_win_get_cursor(0)
            return
        end
        if vim.v.operator == "y" then
            local last_pos = vim.b.user_yank_last_pos
            if last_pos then vim.api.nvim_win_set_cursor(0, last_pos) end
        end
        vim.b.user_yank_last_pos = nil
    end,
})

-- Jump to last edit position
autocmd("LastEdit", {
    event = "BufReadPost",
    callback = function(ev)
        local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
        local line_count = vim.api.nvim_buf_line_count(ev.buf)
        if mark[1] > 0 and mark[1] <= line_count then pcall(vim.api.nvim_win_set_cursor, 0, mark) end
    end,
})

-- Disable undofile for temp / vcs messages
autocmd("NoUndoTemp", {
    event = "BufWritePre",
    pattern = { "/tmp/*", "COMMIT_EDITMSG", "MERGE_MSG", "*.tmp", "*.bak" },
    callback = function()
        vim.opt_local.undofile = false
    end,
})

-- Cursorline only in focused window
autocmd("CursorLineFocus", {
    event = { "WinEnter", "BufEnter", "InsertLeave" },
    callback = function()
        if not vim.wo.cursorline and not is_special_ui_ft() then vim.wo.cursorline = true end
    end,
})

autocmd("CursorLineBlur", {
    event = { "WinLeave", "BufLeave", "InsertEnter" },
    callback = function()
        if vim.wo.cursorline and not is_special_ui_ft() then vim.wo.cursorline = false end
    end,
})

autocmd("CheckTime", {
    event = "FocusGained",
    command = "checktime",
})

autocmd("EqualWindows", {
    event = "VimResized",
    callback = function()
        vim.cmd("tabdo wincmd =")
    end,
})

autocmd("FormatOptions", {
    event = "FileType",
    callback = function()
        vim.bo.formatoptions = vim.bo.formatoptions:gsub("[cro]", "")
    end,
})

autocmd("DashboardTabline", {
    event = "FileType",
    pattern = { "alpha", "snacks_dashboard" },
    callback = function()
        vim.opt_local.showtabline = 0
    end,
})

autocmd("MarkdownWrap", {
    event = "FileType",
    pattern = "markdown",
    callback = function()
        vim.opt_local.wrap = true
    end,
})

autocmd("DapReplComplete", {
    event = "FileType",
    pattern = "dap-repl",
    callback = function()
        pcall(function()
            require("dap.ext.autocompl").attach()
        end)
    end,
})

autocmd("ClangdHeader", {
    event = "FileType",
    pattern = { "c", "cpp" },
    callback = function(ev)
        vim.keymap.set("n", "<leader>h", require("keymap.helpers").switch_source_header, {
            buffer = ev.buf,
            desc = "clangd: Open source/header in vertical split",
        })
    end,
})

autocmd("YankHighlight", {
    event = "TextYankPost",
    callback = function()
        vim.highlight.on_yank({ higroup = "IncSearch", timeout = 300 })
    end,
})

return event
