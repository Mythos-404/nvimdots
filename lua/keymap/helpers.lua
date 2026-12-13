---@diagnostic disable: undefined-global
local M = {}

function M.command_panel()
    require("telescope.builtin").keymaps({
        lhs_filter = function(lhs)
            return not string.find(lhs, "Þ")
        end,
        layout_config = {
            width = 0.6,
            height = 0.6,
            prompt_position = "top",
        },
    })
end

---Delete a buffer without disrupting the window layout.
---When it is the last listed buffer, quit Neovim instead of leaving
---an empty scratch buffer behind (nvim-bufdel style behavior).
---@param buf? integer
function M.bufdelete(buf)
    local target ---@type integer
    if buf == nil or buf == 0 then
        target = vim.api.nvim_get_current_buf()
    else
        target = buf
    end
    if not vim.api.nvim_buf_is_valid(target) then
        return
    end

    local listed = vim.tbl_filter(function(b)
        return vim.bo[b].buflisted
    end, vim.api.nvim_list_bufs())

    if vim.tbl_contains(listed, target) and #listed <= 1 then
        local discard = false
        if vim.bo[target].modified then
            local ok, choice = pcall(
                vim.fn.confirm,
                ("Save changes to %q?"):format(vim.fn.bufname(target)),
                "&Yes\n&No\n&Cancel"
            )
            if not ok or choice == 0 or choice == 3 then
                return
            elseif choice == 1 then
                vim.api.nvim_buf_call(target, vim.cmd.write)
            else
                discard = true
            end
        end

        if discard then
            vim.cmd("bdelete! " .. target)
        end
        vim.cmd("confirm qall")
        return
    end

    require("snacks").bufdelete(target)
end

function M.flash_esc_or_noh()
    local flash_active, state = pcall(function()
        return require("flash.plugins.char").state
    end)
    if not (flash_active and state) then return pcall(vim.cmd.noh) end
    state:hide()
end

function M.toggle_inlayhint()
    local is_enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = 0 })

    vim.lsp.inlay_hint.enable(not is_enabled)
    vim.notify(
        (is_enabled and "Inlay hint disabled successfully" or "Inlay hint enabled successfully"),
        vim.log.levels.INFO,
        { title = "LSP Inlay Hint" }
    )
end

function M.toggle_virtualtext()
    local _vt_enabled = require("core.settings").diagnostics_virtual_text
    if _vt_enabled then
        local vt_config = not vim.diagnostic.config().virtual_text
        vim.diagnostic.config({ virtual_text = vt_config })
        vim.notify(
            (vt_config and "Virtual text is now displayed" or "Virtual text is now hidden"),
            vim.log.levels.INFO,
            { title = "LSP Diagnostic" }
        )
    end

    local _vl_enabled = require("core.settings").diagnostics_virtual_lines
    if _vl_enabled then
        local vl_config = not vim.diagnostic.config().virtual_lines
        vim.diagnostic.config({ virtual_lines = vl_config })
        vim.notify(
            (vl_config and "Virtual lines is now displayed" or "Virtual lines is now hidden"),
            vim.log.levels.INFO,
            { title = "LSP Diagnostic" }
        )
    end
end

local telescope_methods = {
    jumps = "jumplist",
    lsp_live_workspace_symbols = "lsp_dynamic_workspace_symbols",
    quickfix_stack = "quickfixhistory",
}

function M.picker(method, tele_opts)
    local settings = require("core.settings")
    if settings.search_backend == "fzf" then
        require("fzf-lua")[method]({
            fzf_opts = { ["--layout"] = settings.search_prompt_position == "top" and "reverse" or "default" },
        })
    else
        require("telescope.builtin")[telescope_methods[method] or method](tele_opts)
    end
end

function M.switch_source_header()
    local buf = vim.api.nvim_get_current_buf()
    local win = vim.api.nvim_get_current_win()
    local client = vim.lsp.get_clients({ bufnr = buf, name = "clangd" })[1]
    if not client then return vim.notify("clangd is not attached to this buffer", vim.log.levels.WARN) end

    local params = vim.lsp.util.make_text_document_params(buf)
    client:request("textDocument/switchSourceHeader", params, function(err, uri)
        -- Don't open a split in an unrelated window if the user moved on.
        if vim.api.nvim_get_current_win() ~= win or vim.api.nvim_get_current_buf() ~= buf then return end
        if err then return vim.notify(err.message, vim.log.levels.ERROR, { title = "clangd" }) end
        if type(uri) ~= "string" or uri == "" then
            return vim.notify("No matching source or header found", vim.log.levels.INFO)
        end
        vim.cmd.vsplit({ args = { vim.uri_to_fname(uri) }, magic = { file = false } })
    end, buf)
end

M.select_chat_model = function()
    local actions = require("telescope.actions")
    local action_state = require("telescope.actions.state")
    local finder = require("telescope.finders")
    local pickers = require("telescope.pickers")
    local theme = require("telescope.themes").get_dropdown()
    local conf = require("telescope.config").values
    local ai = require("utils.ai")
    local choices = ai.get_all_codecompanion_choices()

    if #choices == 0 then
        vim.notify("No AI adapters configured in core.settings.ai_adapters", vim.log.levels.WARN, { title = "CodeCompanion" })
        return
    end

    pickers
        .new(theme, {
            prompt_title = "(CodeCompanion) Select Adapter & Model",
            finder = finder.new_table({
                results = choices,
                entry_maker = function(entry)
                    return {
                        value = entry,
                        display = entry.label,
                        ordinal = entry.adapter .. " " .. entry.adapter_label .. " " .. (entry.model or ""),
                    }
                end,
            }),
            sorter = conf.generic_sorter(theme),
            attach_mappings = function(bufnr)
                actions.select_default:replace(function()
                    actions.close(bufnr)
                    local selection = action_state.get_selected_entry()
                    if not selection then return end
                    local choice = selection.value
                    ai.set_codecompanion_selection(choice.adapter, choice.model)

                    local ok_cfg, cc_config = pcall(require, "codecompanion.config")
                    if ok_cfg and cc_config.interactions then
                        for _, key in ipairs({ "chat", "inline", "cmd", "background" }) do
                            if cc_config.interactions[key] then
                                cc_config.interactions[key].adapter = choice.adapter
                            end
                        end
                    end

                    local ok_cc, codecompanion = pcall(require, "codecompanion")
                    if ok_cc and codecompanion.last_chat then
                        local chat = codecompanion.last_chat()
                        if chat and chat.change_adapter then
                            pcall(chat.change_adapter, chat, {
                                adapter = choice.adapter,
                                model = choice.model,
                            })
                        end
                    end

                    vim.notify(
                        ("Adapter: %s | Model: %s"):format(choice.adapter_label, choice.model or "default"),
                        vim.log.levels.INFO,
                        { title = "CodeCompanion" }
                    )
                end)

                return true
            end,
        })
        :find()
end

M.select_minuet_preset = function()
    local actions = require("telescope.actions")
    local action_state = require("telescope.actions.state")
    local finder = require("telescope.finders")
    local pickers = require("telescope.pickers")
    local theme = require("telescope.themes").get_dropdown()
    local conf = require("telescope.config").values
    local ai = require("utils.ai")

    local presets = ai.get_minuet_presets()
    local names = vim.tbl_keys(presets)
    table.sort(names)

    if #names == 0 then
        vim.notify("No Minuet-compatible adapters found in core.settings.ai_adapters", vim.log.levels.WARN, { title = "Minuet" })
        return
    end

    local current = ai.get_prediction_adapter_name()
    local choices = {}
    for _, name in ipairs(names) do
        local preset = presets[name]
        local provider_opts = preset.provider_options[preset.provider] or {}
        local marker = (name == current) and "* " or "  "
        table.insert(choices, {
            name = name,
            provider = preset.provider,
            model = provider_opts.model or "default",
            label = ("%s%s · %s (%s)"):format(marker, name, provider_opts.model or "default", preset.provider),
        })
    end

    pickers
        .new(theme, {
            prompt_title = "(Minuet) Select Preset",
            finder = finder.new_table({
                results = choices,
                entry_maker = function(entry)
                    return {
                        value = entry,
                        display = entry.label,
                        ordinal = entry.name .. " " .. entry.model .. " " .. entry.provider,
                    }
                end,
            }),
            sorter = conf.generic_sorter(theme),
            attach_mappings = function(bufnr)
                actions.select_default:replace(function()
                    actions.close(bufnr)
                    local selection = action_state.get_selected_entry()
                    if not selection then return end
                    local choice = selection.value
                    ai.set_active_minuet_preset(choice.name)
                    require("minuet").change_preset(choice.name)
                end)

                return true
            end,
        })
        :find()
end

return M
