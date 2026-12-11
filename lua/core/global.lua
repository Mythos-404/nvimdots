local global = {}
local os_name = vim.uv.os_uname().sysname
local realpath = vim.uv.fs_realpath

function global:load_variables()
    self.is_mac = os_name == "Darwin"
    self.is_linux = os_name == "Linux"
    self.is_windows = os_name == "Windows_NT"
    self.is_wsl = vim.fn.has("wsl") == 1
    local config_dir = (vim.env.NVIMDOTS_CONFIG_DIR and vim.env.NVIMDOTS_CONFIG_DIR ~= "")
            and vim.env.NVIMDOTS_CONFIG_DIR
        or vim.fn.stdpath("config")
    self.vim_path = realpath(config_dir) or config_dir --[[ @as string ]]
    self.data_dir = ("%s/site/"):format(vim.fn.stdpath("data"))
    self.cache_dir = vim.fn.stdpath("cache") --[[ @as string]]
    self.plugins_dir = self.vim_path .. "/lua/plugins"
    self.home = self.is_windows and vim.env.USERPROFILE or vim.env.HOME
end

global:load_variables()

return global
