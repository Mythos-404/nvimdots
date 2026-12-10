local Plugin = require("core.plugin")

return Plugin:new("milanglacier/minuet-ai.nvim")
    :enabled(require("core.settings").use_minuet)
    :lazy(true)
    :on("InsertEnter")
    :dep("nvim-lua/plenary.nvim")
    :config(function()
        local prediction = require("utils.ai").get_prediction_config()
        if not prediction then
            vim.notify(
                "Minuet requires `pred_adapter` in `core.settings.ai_adapters` with `base_url` + `fim_url` or `type = 'openai-compatible'`.",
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
                [prediction.provider] = {
                    api_key = prediction.api_key,
                    end_point = prediction.end_point,
                    model = prediction.model,
                    name = prediction.name,
                    optional = prediction.optional,
                },
            },
            blink = {
                enable_auto_complete = true,
            },
        })
    end)
