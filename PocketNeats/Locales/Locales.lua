-- The languages: English is the base and the fallback, the addon follows the language of the game.
-- One file per language (en.lua, de.lua, ...), each with every key; a missing one falls back to English.
local _, ns = ...
ns.TAGS = { "en", "de", "es", "fr", "pl", "pt", "ru", "zh" }
local CLIENT = { enUS = "en", enGB = "en", deDE = "de", esES = "es", esMX = "es", frFR = "fr", plPL = "pl", ptBR = "pt", ptPT = "pt",
    ruRU = "ru", zhCN = "zh", zhTW = "zh" }
ns.T = {}
ns.lang = CLIENT[GetLocale()] or "en"
-- Whether a language file fills its table: only English and the game's own language take memory (the tests read them all)
function ns.Speaks(tag) return tag == "en" or tag == ns.lang or ns.allTexts == true end
local mine -- the language files come after this one
-- not ns.L: that one is the engine's (Engine/Locales.lua)
ns.Words = setmetatable({}, { __index = function(_, k)
    mine = mine or ns.T[ns.lang] or {}
    return mine[k] or ns.T.en[k] or k
end })
