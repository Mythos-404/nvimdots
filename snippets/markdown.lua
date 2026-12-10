---@diagnostic disable: undefined-global

return {
    s(
        { trig = "h", desc = "Header level" },
        c(1, {
            t("###"),
            t("####"),
            t("#####"),
            t("######"),
        })
    ),

    s(
        { trig = "l", desc = "Links" },
        c(1, {
            fmt("[{}]({})", { i(2, "text"), i(1, "url") }),
            fmt("![{}]({})", { i(2, "alt_text"), i(1, "path") }),
        })
    ),

    s(
        { trig = "todo", desc = "Todo code" },
        fmt(
            "> [!{}]\n> ",
            c(1, {
                t("Note"),
                t("Tip"),
                t("Warning"),
                t("Important"),
                t("Caution"),
            })
        )
    ),

    s(
        { trig = "det", desc = "Folded block" },
        fmt(
            [[
            <details>

            <summary>{}</summary>

            {}

            </details>]],
            { i(1, "..."), dl(2, l.TM_SELECTED_TEXT) }
        )
    ),
}
