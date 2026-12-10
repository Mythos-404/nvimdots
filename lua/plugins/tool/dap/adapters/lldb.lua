-- https://github.com/mfussenegger/nvim-dap/wiki/Debug-Adapter-installation#ccrust-via-lldb-vscode
return function()
    local dap = require("dap")
    local helpers = require("plugins.tool.dap.helpers")
    local tools = require("core.tools")

    dap.adapters.lldb = function(callback)
        local command = tools.executable("lldb-dap", true) or tools.executable("lldb-vscode")
        if not command then return end
        callback({
            type = "executable",
            command = command,
            name = "lldb",
        })
    end
    dap.configurations.c = {
        {
            name = "Launch",
            type = "lldb",
            request = "launch",
            program = function()
                return helpers.input_exec_path()
            end,
            cwd = "${workspaceFolder}",
            args = function()
                return helpers.input_args()
            end,
            env = helpers.get_env(),
            runInTerminal = false,
        },
    }

    dap.configurations.cpp = dap.configurations.c
    dap.configurations.rust = dap.configurations.c
end
