-- The guide plate against the real Polestar and its guides, on Polestar's own fake client:
-- lua5.1 tests/gui/guide-real.lua <polestar checkout> [level] [ru|en] [more guide ids, by comma]
-- real Polestar + Horde guides on its own client stub, plain Lua 5.1
POLE=arg[1] or "."
local function rd(p) return POLE.."/tests/lua/"..p end
dofile(rd"wow_stub.lua") dofile(rd"stub_world.lua")
GetLocale=function() return LOC or "ruRU" end
local NS={}
local function loadfiles(addon)
  local root=POLE.."/addon/"..addon.."/"
  NS[addon]=NS[addon] or {}
  local function one(p) p=p:gsub("\\","/")
    if p:match("%.xml$") then local dir=p:match("^(.-)[^/]*$") local s=assert(io.open(root..p)):read"*a" s=s:gsub("<!%-%-.-%-%->","")
      for tag,f in s:gmatch('<(%a+)%s+file="(.-)"') do one(dir..f) end
    elseif p:match("%.lua$") then local ch,e=loadfile(root..p) if not ch then error(e) end
      local ok,e=pcall(ch,addon,NS[addon]) if not ok then print("LOAD",p,e) end end end
  for l in io.lines(root..addon..".toc") do l=l:gsub("%s+$","") if l~="" and not l:match("^#") then one(l) end end
  stub.addonsLoaded[addon]=true stub.addonLoaded(addon)
end
local w=stub.world or world
w.addMap(1413,{name="Степи",c=1,left=2622,right=-7510,top=1612,bottom=-5143}) w.addMap(1411,{name="Дуротар",c=1,left=-1962,right=-7249,top=1808,bottom=-1716})
w.moveTo(1413,52,30) w.setLevel(tonumber(arg[2]) or 14)
UnitFactionGroup=function() return "Horde","Орда" end
UnitRace=function() return "Орк","Orc",2 end UnitClass=function() return "Охотник","HUNTER",3 end
loadfiles"Polestar" if arg[3]~="en" then loadfiles"Polestar_ruRU" end loadfiles"Polestar_Guides" loadfiles"Polestar_Guides_Horde"
stub.login() stub.advance(2)
local P=Polestar
print("tabs",P.Engine.GetTabs and #P.Engine.GetTabs() , "guide",P.Engine.GetGuide() and P.Engine.GetGuide().id, P.Engine.GetStepIndex())
local HGROOT=arg[0]:match("^(.*)/tests/gui/[^/]*$").."/PocketGUI/"
local ns={} local errs={}
geterrorhandler=function() return function(e) errs[#errs+1]=tostring(e) print("ERR",e) end end
for _,f in ipairs{"Locales/Locales", "Locales/en", "Locales/ru", "Core","Style","Places","Map/Map", "Map/Menu", "Map/Friends", "Map/Auras","Map/Quests","Guide/Read", "Guide/Arrow", "Guide/Guide"} do assert(loadfile(HGROOT..f..".lua"))("PocketGUI",ns) end
PocketGUIDB=nil
stub.fire("ADDON_LOADED","PocketGUI") stub.fire("PLAYER_LOGIN") stub.fire("PLAYER_ENTERING_WORLD") stub.advance(3)
local HG,G=ns.HG,ns.Guide
print("state",HG.State("guide"),HG.State("map"))
local function txt(v) print("==",v.state,v.at,v.total,v.live and "live" or "look",v.title,"@",v.place or "-","done",v.done,"next",v.next,v.others,"asks",v.asks,"undo",v.undo) for _,g in ipairs(v.goals or {}) do print("  ",g.now and ">" or " ",g.i,g.text,g.cur and g.cur.."/"..g.max or "",g.pic:match("[^\\]+$"),g.tick and "TICK" or "") end if v.note then print("   note",v.note:sub(1,160)) end end
P.Engine.SetGuide("forever/horde/02-the-barrens") stub.advance(1)
txt(G.View())
print("shown",PocketGUIGuide:IsShown(),P.Get("ui.shown"),PolestarGuideFrame and PolestarGuideFrame:IsShown(), stub.json(P.Get("nav.arrowPos")),stub.json(P.QoL.Buttons.SavedPos()))
P.Bindings.Next() stub.advance(1) txt(G.View())
P.Engine.LookAt(P.Engine.GetLiveStep()) stub.advance(1)
local w=stub.world
for _,q in ipairs{6365,844,869} do w.accept(q,{{required=7,fulfilled=2}},"q"..q) stub.advance(1) txt(G.View()) end
P.Engine.Skip() stub.advance(1) txt(G.View()) if P.Engine.UndoSkip then P.Engine.UndoSkip() end stub.advance(1) txt(G.View())
for i=1,8 do P.Engine.Skip() stub.advance(.5) txt(G.View()) end
for id in (arg[4] or ""):gmatch("[^,]+") do P.Engine.SetGuide(id) stub.advance(1) txt(G.View()) end
do -- inside a dungeon, with Polestar's own sample run (its dungeon data is not in its repository) and its real window
  local R,run=P.Dungeons.Run,P.Dungeons.Run.Model
  local m=P.UI.DungeonTracker.Sample() R.Model=function() return m end
  local function look(t) P.UI.DungeonTracker.Refresh() G.Draw() local T=PolestarDungeonTracker print(t,"its window",T and T:IsShown(),"ours",PocketGUIGuide.here:IsShown(),"step",PocketGUIGuide.title:IsShown()) end
  G.Draw() look("dungeon")
  local d=G.Dungeon() print(d.name,d.done.."/"..d.total) for _,l in ipairs(d.lines) do print("  ",l.kind,l.text,l.count,l.boss) end
  HG.SetPart("guide",false) P.Set("ui.shown",false) print("our part off: its window",PolestarDungeonTracker:IsShown()) P.UI.DungeonTracker.Refresh() print("and after its refresh",PolestarDungeonTracker:IsShown())
  HG.SetPart("guide",true) stub.advance(2) look("on again")
  R.Model=run P.UI.DungeonTracker.Refresh() G.Draw() look("outside")
end
PocketGUIGuide.pause:GetScript("OnClick")() stub.advance(1) print("hide",G.View().state,"plate",PocketGUIGuide:IsShown(),"arrow gone",P.ArrowHidden())
PocketGUIGuide.wide:GetScript("OnClick")() stub.advance(1) print("unhide",G.View().state,"hidden",P.Hidden(),"arrow gone",P.ArrowHidden())
P.Set("ui.shown",true) stub.advance(1) print(G.View().state,PocketGUIGuide:IsShown())
HG.SetPart("guide",false) stub.advance(1) print("after off",P.Get("ui.shown"),stub.json(P.Get("nav.arrowPos")),stub.json(P.QoL.Buttons.SavedPos()),P.Get("qol.hideButtonsWithGuide"),P.Get("qol.targetSimple"),next(HG.DB("guide").kept))
print("errors",#errs)
