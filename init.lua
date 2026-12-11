if vim.loader then
    vim.loader.enable()
end

if vim.env.NVIMDOTS_CONFIG_DIR and vim.env.NVIMDOTS_CONFIG_DIR ~= "" then
    vim.opt.rtp:prepend(vim.env.NVIMDOTS_CONFIG_DIR)
end

if not vim.g.vscode then
    require("core")
end
