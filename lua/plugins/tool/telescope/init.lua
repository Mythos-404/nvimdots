---@diagnostic disable: undefined-field, different-requires
local Plugin = require("core.plugin")

local icons = { ui = require("utils.icons").get("ui", true) }

local helpers = require("keymap.helpers")
local map_cr = require("keymap.bind").map_cr
local map_callback = require("keymap.bind").map_callback

local first_arg = vim.fn.argv(0) --[[@as string]]
local directory_start = vim.fn.argc(-1) == 1 and vim.fn.isdirectory(first_arg) == 1

local function open_search(collection)
    return map_callback(function()
        -- search.nvim returns to the original window on every tab change.
        if vim.bo.filetype == "minifiles" and require("mini.files").close() == false then return end
        require("search").open({ collection = collection })
    end)
end

local plugin = Plugin
    :new("nvim-telescope/telescope.nvim")
    :lazy(true)
    :cmd("Telescope")
    :dep("nvim-lua/plenary.nvim")
    -- Record visits even when no picker has been opened.
    :dep(
        Plugin:new("nvim-telescope/telescope-frecency.nvim")
        :main("frecency")
        :on("VeryLazy")
        :dep("nvim-lua/plenary.nvim")
        :opts({
            use_sqlite = false,
            show_scores = true,
            show_unindexed = true,
            ignore_patterns = { "*.git/*", "*/tmp/*" },
        })
    )
    :dep(Plugin:new("FabianWirth/search.nvim"):opts(function()
        return require("plugins.tool.telescope.search")(directory_start)
    end))
    :dep(
        Plugin:new("Mythos-404/project.nvim")
        :name("project_nvim")
        :on("CursorHold", "CursorHoldI")
        :opts(require("plugins.tool.telescope.project"))
    )
    :dep(
        Plugin:new("nvim-telescope/telescope-fzf-native.nvim")
        :build(
            "cmake -S. -Bbuild -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release --target install"
        )
    )
    :config(function()
        local telescope = require("telescope")

        telescope.setup({
            defaults = {
                vimgrep_arguments = {
                    "rg",
                    "--no-heading",
                    "--with-filename",
                    "--line-number",
                    "--column",
                    "--smart-case",
                },
                initial_mode = "insert",
                prompt_prefix = " " .. icons.ui.Telescope .. " ",
                selection_caret = icons.ui.ChevronRight,
                scroll_strategy = "limit",
                results_title = false,
                layout_strategy = "horizontal",
                path_display = { "absolute" },
                selection_strategy = "reset",
                sorting_strategy = "ascending",
                color_devicons = true,
                file_ignore_patterns = { ".git/", ".cache", "build/", "%.class", "%.pdf", "%.mkv", "%.mp4", "%.zip" },
                layout_config = {
                    horizontal = {
                        prompt_position = require("core.settings").search_prompt_position,
                        preview_width = 0.55,
                        results_width = 0.8,
                    },
                    vertical = {
                        mirror = false,
                    },
                    width = 0.85,
                    height = 0.92,
                    preview_cutoff = 120,
                },
                file_previewer = require("telescope.previewers").vim_buffer_cat.new,
                grep_previewer = require("telescope.previewers").vim_buffer_vimgrep.new,
                qflist_previewer = require("telescope.previewers").vim_buffer_qflist.new,
                file_sorter = require("telescope.sorters").get_fuzzy_file,
                generic_sorter = require("telescope.sorters").get_generic_fuzzy_sorter,
                buffer_previewer_maker = require("telescope.previewers").buffer_previewer_maker,
            },
            extensions = {
                aerial = {
                    show_lines = false,
                    show_nesting = {
                        ["_"] = false, -- This key will be the default
                        lua = true,    -- You can set the option for specific filetypes
                    },
                },
                fzf = {
                    fuzzy = false,
                    override_generic_sorter = true,
                    override_file_sorter = true,
                    case_mode = "smart_case",
                },
                egrepify = {
                    lnum = true,
                    col = false,
                    results_ts_hl = true,
                    prefixes = {
                        -- ADDED ! to invert matches
                        -- example prompt: ! sorter
                        -- matches all lines that do not comprise sorter
                        -- rg --invert-match -- sorter
                        ["!"] = {
                            flag = "invert-match",
                        },

                        -- #$REMAINDER
                        -- # is caught prefix
                        -- `input` becomes $REMAINDER
                        -- in the above example #lua,md -> input: lua,md
                        ["#"] = {
                            flag = "glob",
                            cb = function(input)
                                return string.format([[*.{%s}]], input)
                            end,
                        },

                        -- filter for (partial) folder names
                        -- example prompt: >conf $MY_PROMPT
                        -- searches with ripgrep prompt $MY_PROMPT in paths that have "conf" in folder
                        -- i.e. rg --glob="**/conf*/**" -- $MY_PROMPT
                        [">"] = {
                            flag = "glob",
                            cb = function(input)
                                return string.format([[**/{%s}*/**]], input)
                            end,
                        },

                        -- filter for (partial) file names
                        -- example prompt: &egrep $MY_PROMPT
                        -- searches with ripgrep prompt $MY_PROMPT in paths that have "egrep" in file name
                        -- i.e. rg --glob="*egrep*" -- $MY_PROMPT
                        ["&"] = {
                            flag = "glob",
                            cb = function(input)
                                return string.format([[*{%s}*]], input)
                            end,
                        },
                    },
                },
                undo = {
                    use_delta = true,
                    use_custom_command = { "sh", "-c", "echo '$DIFF' | delta" },
                    side_by_side = false,
                },
                advanced_git_search = {
                    -- fugitive or diffview
                    diff_plugin = "fugitive",
                    -- customize git in previewer
                    -- e.g. flags such as { "--no-pager" }, or { "-c", "delta.side-by-side=false" }
                    git_flags = { "-c", "delta.side-by-side=true" },
                    entry_default_author_or_date = "author", -- one of "author" or "date"
                    keymaps = {
                        -- following keymaps can be overridden
                        toggle_date_author = "<C-w>",
                        open_commit_in_browser = "<C-o>",
                        copy_commit_hash = "<C-y>",
                        show_entire_commit = "<C-e>",
                    },
                },
            },
        })

        if not pcall(telescope.load_extension, "fzf") then
            vim.notify("Failed to load extension 'fzf'", vim.log.levels.WARN, { title = "Telescope Extension" })
        end
    end)
    :lazy_keys({
        ["n|<C-A-p>"] = map_callback(function()
            helpers.command_panel()
        end):with_desc("tool: Toggle command panel"),
        ["n|<leader>ff"] = open_search("file"):with_desc("tool: Find files"),
        ["n|<leader>fp"] = open_search("pattern"):with_desc("tool: Find patterns"),
        ["n|<leader>fw"] = map_callback(function()
            helpers.picker("lsp_live_workspace_symbols")
        end):with_desc("tool: Search workspace symbols"),
        ["n|<leader>fj"] = map_callback(function()
            helpers.picker("jumps")
        end):with_desc("tool: Search jump history"),
        ["v|<leader>fs"] = map_callback(function()
            local is_config = vim.uv.cwd() == require("core.global").vim_path
            if require("core.settings").search_backend == "fzf" then
                require("fzf-lua").grep_project({
                    search = require("fzf-lua.utils").get_visual_selection(),
                    rg_opts = "--column --line-number --no-heading --color=always --smart-case"
                        .. (is_config and " --no-ignore --hidden --glob '!.git/*'" or ""),
                    fzf_opts = {
                        ["--layout"] = require("core.settings").search_prompt_position == "top" and "reverse"
                            or "default",
                    },
                })
            else
                require("telescope.builtin").grep_string(is_config and { additional_args = { "--no-ignore" } } or {})
            end
        end):with_desc("tool: Find word under cursor"),
        ["n|<leader>fg"] = open_search("git"):with_desc("tool: Locate Git objects"),
        ["n|<leader>fd"] = open_search("dossier"):with_desc("tool: Retrieve dossiers"),
        ["n|<leader>fm"] = open_search("misc"):with_desc("tool: Miscellaneous"),
        ["n|<leader>fr"] = map_cr("Telescope resume"):with_desc("tool: Resume last search"),
        ["n|<leader>fR"] = map_callback(function()
            if require("core.settings").search_backend == "fzf" then require("fzf-lua").resume() end
        end):with_desc("tool: Resume last fzf search"),
    })

if directory_start then plugin:on("VeryLazy") end

return {
    plugin,
    Plugin:new("jvgrootveld/telescope-zoxide"):lazy(true),
    Plugin:new("debugloop/telescope-undo.nvim"):lazy(true),
    Plugin:new("fdschmidt93/telescope-egrepify.nvim"):lazy(true),
    Plugin:new("aaronhallaert/advanced-git-search.nvim")
        :lazy(true)
        :cmd("AdvancedGitSearch")
        :dep("nvim-telescope/telescope.nvim")
        :dep(
            Plugin:new("tpope/vim-fugitive")
            :cmd("G", "Git", "GBrowse", "Gdiffsplit")
            :on("CmdUndefined G*")
            :dep("tpope/vim-rhubarb")
        )
        :config(function()
            require("telescope").load_extension("advanced_git_search")
        end),
}
