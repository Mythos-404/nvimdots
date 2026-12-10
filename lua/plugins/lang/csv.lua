local Plugin = require("core.plugin")

return Plugin:new("chrisbra/csv.vim")
    :lazy(true)
    :ft("csv", "tsv")
