local Plugin = require("core.plugin")
local tools = require("core.tools")

local plugin = Plugin:new("neovim/nvim-lspconfig")
    :lazy(true)
    :on("User FileIdle")
    :cmd("Neoconf")
    :dep(Plugin:new("folke/neoconf.nvim"):opts(require("plugins.completion.lspcfg.neoconfig")))
    :config(require("plugins.completion.lspcfg.lspconfig"))

-- nvim-lspconfig only defines these commands on versions without built-in :lsp.
if vim.fn.exists(":lsp") ~= 2 then plugin:cmd("LspInfo", "LspLog", "LspStart", "LspRestart", "LspStop") end

if tools.use_mason() then
    plugin:cmd("LspInstall", "LspUninstall")
    plugin:dep("mason-org/mason.nvim")
    plugin:dep("mason-org/mason-lspconfig.nvim")
end

return plugin
