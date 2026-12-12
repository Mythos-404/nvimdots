---@diagnostic disable: undefined-field
---@param directory_start boolean
return function(directory_start)
    local vim_path = require("core.global").vim_path
    local search_backend = require("core.settings").search_backend
    local use_fzf = search_backend == "fzf"
    local fzf = use_fzf and require("fzf-lua")
    local extensions = require("telescope").extensions
    local builtins = require("telescope.builtin")
    local prompt_pos = require("core.settings").search_prompt_position

    -- fzf runs in terminal mode, outside search.nvim's normal/insert mappings.
    local function switch_tab(direction)
        return function(_, opts)
            local search = require("search")
            search.current_prompt = opts.last_query or ""
            search.opened_from_buffer = true
            search[direction](false)
        end
    end

    -- fzf-lua mutates its options, so each picker needs its own table.
    local function picker_opts()
        if not fzf then return {} end
        return {
            fzf_opts = { ["--layout"] = prompt_pos == "top" and "reverse" or "default" },
            actions = {
                ["alt-i"] = switch_tab("next_tab"),
                ["alt-o"] = switch_tab("previous_tab"),
            },
            winopts = {
                on_create = function()
                    -- A normal-mode tab switch would otherwise send <Esc> and close fzf.
                    require("search").opened_from_buffer = true
                    -- Enter terminal mode before search.nvim replays the Telescope prompt.
                    if vim.fn.mode() == "i" then vim.api.nvim_feedkeys("i", "ni", false) end
                end,
            },
        }
    end

    local function file_opts(cwd)
        local opts = picker_opts()
        if cwd == vim_path then opts.no_ignore = true end
        return opts
    end

    -- Normalization runs fzf --version and captures the working directory.
    local initial_cwd, initial_opts
    if directory_start and fzf and vim.fn.executable("fzf") == 1 then
        initial_cwd = vim.uv.cwd()
        local opts = file_opts(initial_cwd)
        -- Avoid spawning a second Neovim for the first Windows file search.
        if vim.fn.has("win32") == 1 then opts.multiprocess = false end
        initial_opts = fzf.config.normalize_opts(opts, "files")
    end

    local function find_files()
        local cwd = vim.uv.cwd()
        local opts = cwd == initial_cwd and initial_opts or file_opts(cwd)
        initial_opts = nil
        return (fzf and fzf.files or builtins.find_files)(opts)
    end

    ---Creates a function that performs a live grep search using the appropriate backend
    ---@param fzf_fn string @Name of the fzf-lua grep function to call (e.g. "live_grep")
    ---@param tb_fn function @Telescope builtin grep function (e.g. `builtin.grep_string`)
    ---@return fun():any @Function that runs the selected grep with proper options
    local function grep_searcher(fzf_fn, tb_fn)
        return function()
            local cwd = vim.uv.cwd()
            local opts = picker_opts()
            if cwd == vim_path then
                if fzf then
                    opts.no_ignore = true
                else
                    opts = { additional_args = { "--no-ignore" } }
                end
            end
            return (fzf and fzf[fzf_fn] or tb_fn)(opts)
        end
    end

    -- Accessing an extension initializes it, so resolve it only when its tab opens.
    local function extension(name, picker)
        return function(...)
            return extensions[name][picker](...)
        end
    end

    -- Tables of pickers
    local pickers = {
        file = {
            { "Files", find_files },
            {
                "Frecency",
                function()
                    extensions.frecency.frecency()
                end,
            },
            {
                "Oldfiles",
                fzf and function()
                    fzf.oldfiles(picker_opts())
                end or builtins.oldfiles,
            },
            { "Buffers", builtins.buffers },
        },
        pattern = {
            { "Word in project", grep_searcher("live_grep", extension("egrepify", "egrepify")) },
            { "Word under cursor", grep_searcher("grep_cword", builtins.grep_string) },
        },
        git = {
            { "Branches", builtins.git_branches },
            { "Commits", builtins.git_commits },
            { "Commit content", extension("advanced_git_search", "search_log_content") },
            { "Diff current file with commit", extension("advanced_git_search", "diff_commit_file") },
        },
        dossier = {
            { "Sessions", extension("persisted", "persisted") },
            {
                "Projects",
                function()
                    extensions.projects.projects({})
                end,
            },
            { "Zoxide", extension("zoxide", "list") },
        },
        misc = {
            {
                "Colorschemes",
                function()
                    builtins.colorscheme({ enable_preview = true })
                end,
            },
            { "Undo History", extension("undo", "undo") },
        },
    }

    -- Build collections
    local collections = {}
    for kind, list in pairs(pickers) do
        local init = { initial_tab = 1, tabs = {} }
        for _, entry in ipairs(list) do
            table.insert(init.tabs, { name = entry[1], tele_func = entry[2] })
        end
        collections[kind] = init
    end

    return {
        mappings = {
            next = "<A-i>",
            prev = "<A-o>",
        },
        collections = collections,
    }
end
