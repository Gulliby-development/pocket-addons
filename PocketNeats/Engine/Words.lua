-- The engine's own lines the player can see, in the languages it brings no file for (it has Russian and English):
-- the words of a miss and its two help buttons. The texts are ENGINE in Locales/, the English one is the engine's key.
local _, ns = ...
local mine = ns.T[ns.lang] and ns.T[ns.lang].ENGINE
if mine and ns.lang ~= "en" and ns.lang ~= "ru" then
    for id, english in pairs(ns.T.en.ENGINE) do ns.L[english] = mine[id] end
end
