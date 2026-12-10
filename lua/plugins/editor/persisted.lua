local Plugin = require("core.plugin")
local map_cu = require("keymap.bind").map_cu

---Read current Git branch directly from `.git/HEAD` without spawning a shell.
---@return string|nil
local function fast_git_branch()
    local uv = vim.uv
    local git_stat = uv.fs_stat(".git")
    if not git_stat then return nil end

    local head_path = ".git/HEAD"
    if git_stat.type == "file" then
        -- Git worktree / submodule: `.git` contains `gitdir: <path>`
        local f = io.open(".git", "r")
        if f then
            local line = f:read("*l")
            f:close()
            local gitdir = line and line:match("^gitdir:%s*(.+)$")
            if gitdir then
                head_path = gitdir:gsub("[/\\]+$", "") .. "/HEAD"
            end
        end
    end

    local f = io.open(head_path, "r")
    if f then
        local line = f:read("*l")
        f:close()
        if line then
            local ref = line:match("^ref:%s*refs/heads/(.+)$")
            if ref then return ref:gsub("%s+$", "") end
            -- Detached HEAD
            return nil
        end
    end

    -- Fallback: invoke git directly without spawning PowerShell
    local res = vim.system({ "git", "branch", "--show-current" }, { text = true }):wait(1000)
    if res.code == 0 and res.stdout then
        local branch = vim.trim(res.stdout)
        return branch ~= "" and branch or nil
    end
    return nil
end

return Plugin:new("olimorris/persisted.nvim")
    :lazy(true)
    :cmd(
        "SessionToggle",
        "SessionStart",
        "SessionStop",
        "SessionSave",
        "SessionLoad",
        "SessionLoadLast",
        "SessionLoadFromFile",
        "SessionDelete"
    )
    :opts({
        save_dir = vim.fn.expand(vim.fn.stdpath("data") .. "/sessions/"),
        autostart = true,
        autoload = false,
        follow_cwd = true,
        use_git_branch = true,
        should_save = function()
            if vim.bo.filetype == "snacks_dashboard" or vim.bo.filetype == "alpha" then
                return false
            end
            for _, buf in ipairs(vim.api.nvim_list_bufs()) do
                if vim.bo[buf].buflisted and vim.bo[buf].buftype == "" and vim.api.nvim_buf_get_name(buf) ~= "" then
                    return true
                end
            end
            return false
        end,
    })
    :config(function(_, opts)
        local persisted = require("persisted")
        persisted.setup(opts)
        persisted.branch = fast_git_branch
    end)
    :lazy_keys({
        ["n|<leader>ss"] = map_cu("SessionSave"):with_desc("session: Save"),
        ["n|<leader>sl"] = map_cu("SessionLoad"):with_desc("session: Load current"),
        ["n|<leader>sd"] = map_cu("SessionDelete"):with_desc("session: Delete"),
    })
