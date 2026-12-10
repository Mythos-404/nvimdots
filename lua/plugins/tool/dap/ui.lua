local M = {}

local debugging = false
local debugging_buf = nil
local saved_k_map = nil

function M.opts()
    local icons = {
        ui = require("utils.icons").get("ui"),
        dap = require("utils.icons").get("dap"),
    }

    return {
        force_buffers = true,
        icons = {
            expanded = icons.ui.ArrowOpen,
            collapsed = icons.ui.ArrowClosed,
            current_frame = icons.ui.Indicator,
        },
        mappings = {
            edit = "e",
            expand = { "<Tab>", "<2-LeftMouse>" },
            open = "o",
            remove = "d",
            repl = "r",
            toggle = "t",
        },
        layouts = {
            {
                elements = {
                    { id = "scopes", size = 0.3 },
                    { id = "watches", size = 0.3 },
                    { id = "stacks", size = 0.3 },
                    { id = "breakpoints", size = 0.1 },
                },
                size = 0.34,
                position = "right",
            },
            {
                elements = {
                    { id = "repl", size = 0.55 },
                    { id = "console", size = 0.45 },
                },
                position = "bottom",
                size = 0.25,
            },
        },
        controls = {
            enabled = true,
            element = "repl",
            icons = {
                pause = icons.dap.Pause,
                play = icons.dap.Play,
                step_into = icons.dap.StepInto,
                step_over = icons.dap.StepOver,
                step_out = icons.dap.StepOut,
                step_back = icons.dap.StepBack,
                run_last = icons.dap.RunLast,
                terminate = icons.dap.Terminate,
            },
        },
        floating = {
            max_height = nil,
            max_width = nil,
            border = "single",
            mappings = {
                close = { "q", "<Esc>" },
            },
        },
        render = { indent = 1, max_value_lines = 85 },
    }
end

---@param dap table
function M.attach(dap)
    local dapui = require("dapui")

    local function debug_init_cb()
        if not debugging then
            local buf = vim.api.nvim_get_current_buf()
            local prev = vim.fn.maparg("K", "n", false, true)
            if prev and not vim.tbl_isempty(prev) and prev.buffer == 1 then
                saved_k_map = prev
            else
                saved_k_map = nil
            end

            debugging = true
            debugging_buf = buf
            vim.keymap.set("n", "K", function()
                require("dapui").eval()
            end, { buffer = buf, desc = "debug: Evaluate under cursor" })
        end
        dapui.open({ reset = true })
    end

    local function debug_terminate_cb()
        if not debugging then return end

        local buf = debugging_buf
        local prev = saved_k_map
        debugging = false
        debugging_buf = nil
        saved_k_map = nil

        if buf and vim.api.nvim_buf_is_valid(buf) then
            pcall(vim.keymap.del, "n", "K", { buffer = buf })
            if prev then
                vim.api.nvim_buf_call(buf, function()
                    pcall(vim.fn.mapset, "n", false, prev)
                end)
            end
        end

        dapui.close()
    end

    dap.listeners.after.event_initialized["dapui_config"] = debug_init_cb
    dap.listeners.before.event_terminated["dapui_config"] = debug_terminate_cb
    dap.listeners.before.event_exited["dapui_config"] = debug_terminate_cb
    dap.listeners.before.disconnect["dapui_config"] = debug_terminate_cb
end

return M
