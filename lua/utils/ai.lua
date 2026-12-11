local M = {}

---@type table<string, string>
local selected_chat_models = {}
---@type string|nil
local active_chat_adapter = nil
---@type string|nil
local active_minuet_preset = nil

local builtin_minuet_providers = {
    openai = "openai",
    anthropic = "claude",
    claude = "claude",
    gemini = "gemini",
    codestral = "codestral",
}

local function get_settings()
    return require("core.settings")
end

---@param name string
---@return table|nil
function M.get_adapter(name)
    local settings = get_settings()
    local adapters = settings.ai_adapters or {}
    return adapters[name]
end

---@param adapter table
---@return string|nil
function M.get_adapter_api_key(adapter)
    local settings = get_settings()
    return adapter.api_key or settings["ai-api-key"] or settings.ai_api_key
end

---@param adapter table
---@return string
function M.get_adapter_endpoint(adapter)
    return (adapter.base_url or "") .. (adapter.chat_url or "")
end

---@param adapter table
---@return string
function M.get_adapter_fim_endpoint(adapter)
    return (adapter.base_url or "") .. (adapter.fim_url or "")
end

---@param adapter table
---@return string[]
function M.get_adapter_models(adapter)
    return adapter.models or {}
end

---@param adapter table
---@return string|nil
function M.get_adapter_default_model(adapter)
    local models = M.get_adapter_models(adapter)
    return adapter.default_model or models[1]
end

---@return string
function M.get_codecompanion_adapter_name()
    local settings = get_settings()
    return active_chat_adapter or settings["codecompanion-adapter"] or settings.codecompanion_adapter or "deepseek"
end

---@param adapter_name string
---@param model? string
function M.set_codecompanion_selection(adapter_name, model)
    active_chat_adapter = adapter_name
    if model then
        selected_chat_models[adapter_name] = model
        vim.g.current_chat_model = model
    end
end

---@param adapter_name? string
---@return string|nil
function M.get_selected_model(adapter_name)
    local name = adapter_name or M.get_codecompanion_adapter_name()
    if selected_chat_models[name] then
        return selected_chat_models[name]
    end
    local adapter = M.get_adapter(name)
    return adapter and M.get_adapter_default_model(adapter) or nil
end

---@return string
function M.get_prediction_adapter_name()
    local settings = get_settings()
    return active_minuet_preset or settings["pred-adapter"] or settings.pred_adapter or M.get_codecompanion_adapter_name()
end

---@param preset_name string
function M.set_active_minuet_preset(preset_name)
    active_minuet_preset = preset_name
end

---@return string[]
function M.get_codecompanion_models()
    local adapter = M.get_adapter(M.get_codecompanion_adapter_name())
    if adapter then
        return M.get_adapter_models(adapter)
    end

    return {}
end

---@return string|nil
function M.get_codecompanion_default_model()
    return M.get_selected_model(M.get_codecompanion_adapter_name())
end

---@class CodeCompanionChoice
---@field adapter string
---@field adapter_label string
---@field model string|nil
---@field label string

---@return CodeCompanionChoice[]
function M.get_all_codecompanion_choices()
    local settings = get_settings()
    local adapters = settings.ai_adapters or {}
    local names = vim.tbl_keys(adapters)
    table.sort(names)

    local current_adapter = M.get_codecompanion_adapter_name()
    local current_model = M.get_selected_model(current_adapter)
    ---@type CodeCompanionChoice[]
    local choices = {}

    for _, name in ipairs(names) do
        local adapter = adapters[name]
        local adapter_label = adapter.name or name
        local models = M.get_adapter_models(adapter)
        if #models > 0 then
            for _, model in ipairs(models) do
                local marker = (name == current_adapter and model == current_model) and "* " or "  "
                table.insert(choices, {
                    adapter = name,
                    adapter_label = adapter_label,
                    model = model,
                    label = ("%s%s · %s"):format(marker, adapter_label, model),
                })
            end
        else
            local marker = (name == current_adapter) and "* " or "  "
            table.insert(choices, {
                adapter = name,
                adapter_label = adapter_label,
                model = nil,
                label = ("%s%s (default)"):format(marker, adapter_label),
            })
        end
    end

    return choices
end

---@param adapter_name? string
---@return table|nil
function M.get_prediction_config(adapter_name)
    local settings = get_settings()
    local name = adapter_name or M.get_prediction_adapter_name()
    local adapter = M.get_adapter(name)
    if not adapter then return nil end

    local is_default_pred = adapter_name == nil or name == (settings["pred-adapter"] or settings.pred_adapter)
    local pred_model = is_default_pred and (settings["pred-model"] or settings.pred_model) or nil
    local pred_optional_params = is_default_pred
        and (settings["pred-optional-params"] or settings.pred_optional_params or {})
        or {}
    local api_key = M.get_adapter_api_key(adapter)

    if adapter.fim_url and adapter.base_url then
        local optional = vim.tbl_deep_extend("force", {
            max_tokens = 256,
            top_p = 0.9,
        }, adapter.optional or {}, pred_optional_params)
        return {
            provider = "openai_fim_compatible",
            options = {
                api_key = api_key,
                end_point = M.get_adapter_fim_endpoint(adapter),
                model = pred_model or adapter.fim_model or M.get_adapter_default_model(adapter),
                name = adapter.name or name,
                optional = optional,
            },
        }
    end

    if (adapter.type == "openai-compatible" or adapter.chat_url) and adapter.base_url then
        local optional = vim.tbl_deep_extend("force", {
            max_tokens = 256,
            top_p = 0.9,
        }, adapter.optional or {}, pred_optional_params)
        return {
            provider = "openai_compatible",
            options = {
                api_key = api_key,
                end_point = M.get_adapter_endpoint(adapter),
                model = pred_model or M.get_adapter_default_model(adapter),
                name = adapter.name or name,
                optional = optional,
            },
        }
    end

    local builtin_provider = builtin_minuet_providers[adapter.adapter or name]
    if builtin_provider then
        local opts = {
            api_key = api_key,
            model = pred_model or adapter.fim_model or M.get_adapter_default_model(adapter),
        }
        if builtin_provider == "claude" then
            opts.max_tokens = (adapter.optional and adapter.optional.max_tokens) or 256
        elseif builtin_provider == "openai" or builtin_provider == "codestral" then
            opts.optional = vim.tbl_deep_extend("force", {
                max_tokens = 256,
                top_p = 0.9,
            }, adapter.optional or {}, pred_optional_params)
        elseif adapter.optional or next(pred_optional_params) ~= nil then
            opts.optional = vim.tbl_deep_extend("force", {}, adapter.optional or {}, pred_optional_params)
        end
        return {
            provider = builtin_provider,
            options = opts,
        }
    end

    return nil
end

---@return table<string, table>
function M.get_minuet_presets()
    local settings = get_settings()
    local adapters = settings.ai_adapters or {}
    local presets = {}

    for name in pairs(adapters) do
        local pred = M.get_prediction_config(name)
        if pred then
            presets[name] = {
                provider = pred.provider,
                provider_options = {
                    [pred.provider] = pred.options,
                },
            }
        end
    end

    return presets
end

return M
