local Plugin = require("core.plugin")

---@param buf integer
---@param ignore_client_id? integer
---@return boolean
local function has_lsp_document_highlight(buf, ignore_client_id)
    local clients = vim.lsp.get_clients({ bufnr = buf, method = "textDocument/documentHighlight" })
    if not ignore_client_id then return #clients > 0 end
    for _, client in ipairs(clients) do
        if client.id ~= ignore_client_id then return true end
    end
    return false
end

---@param buf integer
---@param ignore_client_id? integer
local function sync_cursorword_state(buf, ignore_client_id)
    if not vim.api.nvim_buf_is_valid(buf) then return end
    -- Let Snacks.words handle buffers with LSP documentHighlight; fall back to mini.cursorword otherwise.
    vim.b[buf].minicursorword_disable = has_lsp_document_highlight(buf, ignore_client_id)
    local mini_cw = rawget(_G, "MiniCursorword")
    if vim.b[buf].minicursorword_disable and mini_cw and mini_cw.auto_unhighlight then
        pcall(mini_cw.auto_unhighlight)
    end
end

return Plugin:new("nvim-mini/mini.cursorword")
    :lazy(true)
    :on("BufReadPost", "BufAdd", "BufNewFile")
    :version(false)
    :config(function()
        require("mini.cursorword").setup({
            -- Delay (in ms) between when cursor moved and when highlighting appeared
            delay = 200,
        })

        require("utils").gen_cursorword_hl()

        local group = vim.api.nvim_create_augroup("MiniCursorwordLspFallback", { clear = true })
        vim.api.nvim_create_autocmd("LspAttach", {
            group = group,
            callback = function(ev)
                sync_cursorword_state(ev.buf)
            end,
        })
        vim.api.nvim_create_autocmd("LspDetach", {
            group = group,
            callback = function(ev)
                sync_cursorword_state(ev.buf, ev.data and ev.data.client_id)
            end,
        })

        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            if vim.api.nvim_buf_is_loaded(buf) then
                sync_cursorword_state(buf)
            end
        end
    end)
