#!/usr/bin/env python3
"""CleanData.lua and CleanCore.lua from Gulli-QuestCleaner: the same rules and data, our own saves and texts.
Usage: build_clean.py <Gulli-QuestCleaner folder> <Gulli Game.lua>"""
import re, sys, pathlib
src, game = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]).read_text()
out = pathlib.Path(__file__).resolve().parent.parent / "PocketHelper"
def cut(text, a, b):
    i = text.index(a); return text[i:text.index(b, i)]
def swap(text, a, b):
    assert text.count(a) == 1, a
    return text.replace(a, b)
data = (src / "Data.lua").read_text()
(out / "CleanData.lua").write_text(swap(data, "ns.Data = D", "ns.QuestData = D"))
q = (src / "Core.lua").read_text()
rules = cut(q, "local ITEM_CLASS_QUEST", "-- Generated from QuestieDB")
body = cut(q, "---- Quests ---", "local f = CreateFrame(")
verdicts = cut(q, "-- Why the cleaner keeps or offers", "-- The line for the Gulli block")
body = swap(body, "    local price = ns.Skin and ns.Skin.AuctionPrice and ns.Skin.AuctionPrice(itemID)\n", "    local price = ns.AuctionPrice(itemID)\n")
body = swap(body, "ns.atBank and ns.Game.BankBags() or {}", "ns.atBank and ns.AllBankBags() or {}")
body = body.replace("ns.atMerchant", "PH.AtMerchant()").replace("/gqc last", "last cleaning").replace("/gqc would", "a cleaning would")
bank = cut(game, "function G.BankBags()", "---- Names ---").replace("G.BankBags", "ns.AllBankBags")
fold = cut(game, "local FOLD = {}", "function G.Fold(s)")
head = '''-- The rules of Gulli-QuestCleaner %s (github.com/Gulliby-development/gulli-toolkit, GPLv3), written by
-- tools/helper/build_clean.py: change the rules there, not here. The tab is Clean.lua.
local _, PH = ...
local ns = {}
PH.CleanCore = ns
local L = PH.CleanTexts

''' % re.search(r"## Version: (\S+)", (src / "Gulli-QuestCleaner.toc").read_text()).group(1)
shim = '''local function data() return PH.QuestData end
local function db() return PH.db.clean end
local function charDB() return PH.cdb.clean end
ns.Print = PH.Print

''' + fold + '''local function lower(s)
    if type(s) ~= "string" or PH.Secret(s) then return "" end
    return (s:lower():gsub("[\\195\\196\\197\\208][\\128-\\191]", FOLD))
end

-- What the auction asks: another price addon's number, else our own reference price.
function ns.AuctionPrice(id)
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if api and api.GetAuctionPriceByItemID then
        local ok, p = pcall(api.GetAuctionPriceByItemID, "PocketHelper", id)
        if ok and type(p) == "number" then return p end
    end
    local m = PH.Market(id)
    return m and m.ref
end

'''
(out / "CleanCore.lua").write_text(head + rules + shim + bank + "\n" + body.rstrip() + "\n\n" + verdicts.rstrip() + "\n")
