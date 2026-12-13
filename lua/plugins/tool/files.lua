---@diagnostic disable: undefined-global
local Plugin = require("core.plugin")

local map_callback = require("keymap.bind").map_callback
local startup_dir

local hidden = { [".git"] = true, [".DS_Store"] = true, __pycache__ = true, node_modules = true }
local prefetch_limit = 1024
---@type table<string, {root: string, input: string, read: fun(): table<string, boolean>}>
local pending = {}

local function filter_entry(entry)
    return not hidden[entry.name]
end

-- mini.files uses C://dir on Windows, while Neovim returns C:/dir.
local function normalize_dir(dir)
    return vim.fs.normalize(dir, { expand_env = false })
end

-- Start Git now. Only join the process when mini.files needs the filtered list.
-- The current directory and its parent can share the same result.
local function query_ignored(root, input)
    local ok, proc = pcall(vim.system, { "git", "-C", root, "check-ignore", "--stdin", "-z" }, { stdin = input })
    local ignored = {}
    return function()
        if ok and proc then
            local result = proc:wait(1500)
            proc = nil
            if result.code == 0 then
                for path in vim.gsplit(result.stdout or "", "\0", { plain = true, trimempty = true }) do
                    ignored[path] = true
                end
            end
        end
        return ignored
    end
end

-- Only speculate on small directories. Large ones use mini.files' own listing.
local function scan_paths(dir)
    local paths = {}
    for name in vim.fs.dir(dir) do
        if not hidden[name] then
            if #paths >= prefetch_limit then return end
            paths[#paths + 1] = vim.fs.joinpath(dir, name)
        end
    end
    if #paths > 0 then return table.concat(paths, "\0") .. "\0" end
end

local function clear_prefetch()
    pending = {}
end

---@param dir string
---@param include_parent? boolean
local function prefetch_ignored(dir, include_parent)
    clear_prefetch()
    dir = normalize_dir(dir)
    local root = vim.fs.root(dir, ".git")
    if not root then return end

    local input = scan_paths(dir)
    if not input then return end
    -- Never send paths outside a worktree to its check-ignore process.
    local parent = include_parent and dir ~= root and vim.fs.dirname(dir)
    local parent_input = parent and scan_paths(parent)
    local read = query_ignored(root, input .. (parent_input or ""))
    pending[dir] = { root = root, input = input, read = read }
    if parent_input then pending[parent] = { root = root, input = parent_input, read = read } end
end

local function sort_entries(entries)
    if #entries == 0 then return entries end
    local default_sort = require("mini.files").default_sort
    local dir = normalize_dir(vim.fs.dirname(entries[1].path))
    local batch = pending[dir]
    pending[dir] = nil
    local root = vim.fs.root(dir, ".git")
    if not root then return default_sort(entries) end

    local paths = {}
    for i, entry in ipairs(entries) do
        paths[i] = vim.fs.joinpath(dir, entry.name)
    end
    -- Consume a prefetch only once, and only for the listing it actually checked.
    -- Subsequent synchronizations must pick up edits to ignore rules and the index.
    local input = table.concat(paths, "\0") .. "\0"
    local read = batch and batch.root == root and batch.input == input and batch.read or query_ignored(root, input)
    local ignored = read()
    local visible = {}
    for i, entry in ipairs(entries) do
        if not ignored[paths[i]] then visible[#visible + 1] = entry end
    end
    return default_sort(visible)
end

return Plugin:new("nvim-mini/mini.files")
    :lazy(true)
    :version(false)
    :init(function()
        if vim.fn.argc(-1) ~= 1 then return end
        local arg = vim.fn.argv(0) --[[@as string]]
        if vim.fn.isdirectory(arg) ~= 1 then return end
        startup_dir = vim.fn.fnamemodify(arg, ":p")
        require("lazy").load({ plugins = { "mini.files" } })
    end)
    :config(function()
        if startup_dir then prefetch_ignored(startup_dir) end

        require("mini.files").setup({
            content = { filter = filter_entry, sort = sort_entries },
            windows = {
                preview = true,
                width_preview = 45,
            },
        })

        local group = vim.api.nvim_create_augroup("mini.files", { clear = true })

        if startup_dir then
            vim.api.nvim_create_autocmd("User", {
                pattern = "MiniFilesExplorerOpen",
                desc = "Draw the startup directory before VeryLazy loads the search backend",
                group = group,
                once = true,
                callback = function()
                    vim.cmd.redraw()
                end,
            })
        end

        vim.api.nvim_create_autocmd("User", {
            pattern = { "MiniFilesExplorerClose", "MiniFilesAction*" },
            desc = "Discard unused Git checks",
            group = group,
            callback = clear_prefetch,
        })
        vim.api.nvim_create_autocmd("User", {
            pattern = "MiniFilesBufferCreate",
            desc = "Define commands/keymaps for mini.files",
            group = group,
            callback = function(args)
                local buf_id = args.data.buf_id
                local map_split = function(lhs, direction)
                    local rhs = function()
                        -- Make new window and set it as target
                        local cur_target = MiniFiles.get_explorer_state().target_window
                        local new_target = vim.api.nvim_win_call(cur_target, function()
                            vim.cmd(direction .. " split")
                            return vim.api.nvim_get_current_win()
                        end)

                        MiniFiles.set_target_window(new_target)
                    end

                    local desc = "filetree: Split " .. direction
                    vim.keymap.set("n", lhs, rhs, { buffer = buf_id, desc = desc })
                end

                map_split("<C-s>", "belowright horizontal")
                map_split("<C-v>", "belowright vertical")
            end,
        })

        vim.api.nvim_create_autocmd("User", {
            pattern = "MiniFilesActionRename",
            desc = "Auto-refactor LSP file",
            group = group,
            callback = function(event)
                Snacks.rename.on_rename_file(event.data.from, event.data.to)
            end,
        })
    end)
    :lazy_keys({
        ["n|<C-n>"] = map_callback(function()
            if MiniFiles.close() ~= nil then return end
            local file = vim.api.nvim_buf_get_name(0)
            if vim.fn.filereadable(file) ~= 1 then return MiniFiles.open() end

            local dir = vim.fs.dirname(file)
            local relative = vim.fs.relpath(vim.fn.getcwd(), dir)
            local reveal = relative and relative ~= "."
            if reveal then prefetch_ignored(dir, true) end
            MiniFiles.open(file)
            if reveal then
                MiniFiles.reveal_cwd()
                clear_prefetch()
            end
        end):with_desc("files: Toggle"),
    })
