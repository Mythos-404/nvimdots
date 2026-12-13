local Plugin = require("core.plugin")
local map_callback = require("keymap.bind").map_callback

-- Resolve on each invocation: project.nvim can change cwd without restarting Neovim.
local function storage_dir()
    local cwd = vim.fn.getcwd()
    local root = vim.fs.root(cwd, ".git") or cwd
    root = vim.fs.normalize(vim.uv.fs_realpath(root) or root)
    if vim.fn.has("win32") == 1 then root = vim.fn.tolower(root) end
    return vim.fs.joinpath(vim.fn.stdpath("data"), "persist-quickfix", vim.fn.sha256(root))
end

local function run(dir, action, file)
    local persist = require("persist-quickfix")
    persist.setup({ storage_dir = dir })
    local ok, err = pcall(persist[action], file)
    if not ok then vim.notify(tostring(err), vim.log.levels.ERROR, { title = "Quickfix" }) end
end

local function confirm(action, name, callback)
    vim.ui.select({ "Cancel", action }, { prompt = ("%s quickfix list %q?"):format(action, name) }, function(choice)
        if choice == action then callback() end
    end)
end

local function save()
    if vim.fn.getqflist({ size = 0 }).size == 0 then
        return vim.notify("Quickfix list is empty", vim.log.levels.INFO)
    end
    local dir = storage_dir()
    vim.ui.input({ prompt = "Save quickfix list as: " }, function(input)
        local name = vim.trim(input or "")
        if name == "" then return end
        if name:find('[%c<>:"/\\|?*]') or name == "." or name == ".." then
            return vim.notify("Invalid quickfix list name", vim.log.levels.WARN)
        end
        -- The prefix also keeps Windows device names (e.g. CON) usable as labels.
        local file = "qf-" .. name .. ".json"
        local write = function()
            run(dir, "save", file)
        end
        if vim.uv.fs_stat(vim.fs.joinpath(dir, file)) then
            confirm("Overwrite", name, write)
        else
            write()
        end
    end)
end

local function choose(action)
    local dir = storage_dir()
    local files = {}
    for file, kind in vim.fs.dir(dir) do
        if kind == "file" and file:match("^qf%-.+%.json$") then table.insert(files, file) end
    end
    if #files == 0 then return vim.notify("No saved quickfix lists for this project", vim.log.levels.INFO) end
    table.sort(files)
    local function display(file)
        return file:sub(4, -6)
    end
    vim.ui.select(files, { prompt = action .. " quickfix list", format_item = display }, function(file)
        if not file then return end
        if action == "Delete" then
            confirm(action, display(file), function()
                run(dir, "delete", file)
            end)
        else
            run(dir, "load", file)
        end
    end)
end

return Plugin:new("brunobmello25/persist-quickfix.nvim"):lazy(true):lazy_keys({
    ["n|<leader>qs"] = map_callback(save):with_desc("quickfix: Save named list"),
    ["n|<leader>ql"] = map_callback(function()
        choose("Load")
    end):with_desc("quickfix: Load saved list"),
    ["n|<leader>qd"] = map_callback(function()
        choose("Delete")
    end):with_desc("quickfix: Delete saved list"),
})
