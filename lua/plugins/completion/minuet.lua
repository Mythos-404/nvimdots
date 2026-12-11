local Plugin = require("core.plugin")
local map_callback = require("keymap.bind").map_callback

return Plugin:new("milanglacier/minuet-ai.nvim")
    :enabled(require("core.settings").use_minuet)
    :lazy(true)
    :on("InsertEnter")
    :cmd("Minuet")
    :dep("nvim-lua/plenary.nvim")
    :config(function()
        local ai = require("utils.ai")
        local prediction = ai.get_prediction_config()
        if not prediction then
            vim.notify(
                "Minuet requires `pred_adapter` in `core.settings.ai_adapters` with `base_url` + `fim_url`, `type = 'openai-compatible'`, or a supported builtin provider.",
                vim.log.levels.WARN,
                { title = "minuet-ai.nvim" }
            )
            return
        end

        require("minuet").setup({
            provider = prediction.provider,
            n_completions = 1,
            context_window = 4096,
            throttle = 1000,
            debounce = 400,
            notify = "warn",
            provider_options = {
                [prediction.provider] = prediction.options,
            },
            presets = ai.get_minuet_presets(),
            blink = {
                enable_auto_complete = true,
            },
        })
    end)
    :lazy_keys({
        ["n|<leader>cm"] = map_callback(function()
                require("keymap.helpers").select_minuet_preset()
            end)
            :with_desc("tool: Select Minuet Preset"),
    })
