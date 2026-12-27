-- Arcadia Food Factory • one independent, per-character workspace.
ArcadiaFoodFactory = {version="1.0.0", Locales={}, revision=0, epoch=0}
SaveVariablesPerCharacter("ArcadiaFoodFactoryDB")
local F=ArcadiaFoodFactory
local code=tostring(GetLanguage() or "EN"):upper():gsub("[_%-]","")
if code:match("^ZHTW") or code:match("^ZHHANT") then code="TW" end
code=code:sub(1,2)
F.language=({KO="KR",JA="JP",ZH="CN"})[code] or code
function F.T(key,...)
    local l=F.Locales[F.language] or F.Locales.EN
    local text=l[key] or F.Locales.EN[key] or key
    if select("#",...)==0 then return text end
    return string.format(text,...)
end
function F.text(key,fallback)
    local v=TEXT and TEXT(key)
    if not v or v=="" or v==key or v=="["..key.."]" then return fallback end
    return v
end
function F.name(id)
    return F.text("Sys"..id.."_name",F.names[id] or tostring(id))
end
function F.art(id)
    local image=id and GetObjectInfo(id,"imageid")
    local path=image and GetObjectInfo(image,"actfield")
    return (path and path~="") and path or "interface/icons/item_fis_025"
end
function F.skill(r)
    return F.text("SYS_SKILLNAME_"..r.skill,r.profession or r.skill).." "..r.level
end
function F.sorted(map,includeZero)
    local ids={}
    for id,n in pairs(map) do if n and (includeZero or n~=0) then ids[#ids+1]=id end end
    table.sort(ids)
    return ids
end
function F.copy(t)
    local dest={}
    for k,v in pairs(t or {}) do dest[k]=v end
    return dest
end
function F.sum(t)
    local n=0
    for _,v in pairs(t or {}) do n=n+v end
    return n
end
function F.add(t,k,n)
    if n and n>0 then t[k]=(t[k] or 0)+n end
end
function F.number(value)
    local n=math.abs(value)
    local text=string.format("%.0f",n):reverse():gsub("(%d%d%d)","%1 "):reverse():gsub("^ ","")
    local sep=(F.language=="DE" or F.language=="TR" or F.language=="ES") and "."
        or (F.language=="PL" or F.language=="FR" or F.language=="RU") and " " or ","
    return (value<0 and "-" or "")..text:gsub(" ",sep)
end
function F.cost(t)
    local words={}
    for _,id in ipairs(F.sorted(t,true)) do
        words[#words+1]=F.number(t[id]).." "..F.text("SYS_MONEY_TYPE_"..id,F.T("currency"..id))
    end
    return #words>0 and table.concat(words,"  +  ") or F.T("free")
end
function F.canPay(t)
    for k,n in pairs(t) do
        local have=GetPlayerCurrency and GetPlayerCurrency(k)
        if type(have)~="number" or have<n then return false,k end
    end
    return true
end
function F.validTarget(value)
    if type(value)=="string" and not value:find("^%d+$") then return end
    local n=tonumber(value)
    if n and n>=0 and n<=9999 and math.floor(n)==n then return n end
end
F.presetKeys={"personal","physical","magical","tank","healer","farm"}
local defaults={
    {1244049,1244060,1244062,200173,200277},
    {1244049,1244050,1244060,1244062,200173,200277},
    {1244052,1244048,1244059,1244063,200277},
    {1244046,1244047,1244051,1244044,1244061},
    {1244042,1244045,1244063,1244046,1244048},
    {200159,200172,1244064,200173}
}
local function fresh(i,old)
    local entry={enabled={},overrides={},globalTarget=F.validTarget(old and old.globalTarget) or 200}
    if old then
        for _,r in ipairs(F.foods) do
            entry.enabled[r.id]=(old.enabled or {})[r.id]==true
            entry.overrides[r.id]=F.validTarget((old.overrides or {})[r.id])
        end
    else
        for _,id in ipairs(defaults[i]) do entry.enabled[id]=true end
    end
    return entry
end
function F.pair()
    local main,sub=UnitClass("player")
    if main and main~="" then return main..(sub and sub~="" and (" / "..sub) or "") end
end
function F.init()
    local player=UnitName("player")
    if not player or player=="" then return false end
    local db=ArcadiaFoodFactoryDB
    if type(db)~="table" or type(db.profiles)~="table" then
        db={profiles={},current=1,schema=1}
        local old=type(CoAFoodSettings)=="table" and CoAFoodSettings[player]
        if type(old)=="table" and type(old.enabled)=="table" then
            db.profiles[1]=fresh(1,old)
            db.imported=true
        end
        ArcadiaFoodFactoryDB=db
    end
    for i=1,#defaults do db.profiles[i]=db.profiles[i] or fresh(i) end
    for _,k in ipairs({"stars","pairs","books","recent"}) do db[k]=db[k] or {} end
    if not db.profiles[db.current] then db.current=1 end
    F.db=db
    local pair=F.pair()
    if not F.job and pair and F.lastPair~=pair then
        if db.profiles[db.pairs[pair]] then db.current=db.pairs[pair] end
        F.lastPair=pair
    end
    F.profile=db.profiles[db.current]
    return true
end
function F.profileName(i)
    return F.db.profiles[i].name or F.T(F.presetKeys[i])
end
function F.target(r,profile)
    local p=profile or F.profile
    return p.overrides[r.id] or p.globalTarget
end
function F.changed()
    F.revision=F.revision+1
    F.review=nil
    F.notice=nil
    F.dirty=true
end
function F.choose(i)
    if F.job or not F.db.profiles[i] then return end
    F.db.current=i
    F.profile=F.db.profiles[i]
    local pair=F.pair()
    if pair and F.db.pairs[pair] then F.db.pairs[pair]=i end
    F.changed()
end
function F.createProfile(name)
    if F.job then return end
    name=tostring(name or ""):match("^%s*(.-)%s*$")
    if name=="" or name:find("[|%c]") then return false end
    for i in ipairs(F.db.profiles) do if F.profileName(i)==name then return false end end
    local p=F.profile
    table.insert(F.db.profiles,{globalTarget=p.globalTarget,enabled=F.copy(p.enabled),overrides=F.copy(p.overrides),name=name})
    F.choose(#F.db.profiles)
    return true
end
function F.notify(msg,kind)
    F.notice=msg
    F.tone=kind or "info"
    F.dirty=true
end
function F.finish(message,kind)
    local running=F.job
    F.job=nil
    F.review=nil
    F.notify(message,kind)
    if running and DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffefc15eFood Factory|r  "..message)
    end
end
function F.stop()
    if F.job then F.finish(F.T("stopped"),"warn") end
end
function F.idle()
    if F.job or (CoACrafting and CoACrafting.state) or (CoARuneCraft and CoARuneCraft.state) then
        F.notify(F.T("busy"),"warn")
        return false
    end
    if CursorHasItem and CursorHasItem() then F.notify(F.T("cursor"),"warn") return false end
    return true
end
function F.same(a,b)
    for id in pairs(F.tracked) do
        if (a[id] or 0)~=(b[id] or 0) then return false end
    end
    return true
end
function F.advance()
    local j=F.job
    if not j then return end
    if j.rev~=F.revision then F.finish(F.T("changed"),"warn") return end
    if j.kind=="craft" then F.craftTick(j)
    elseif j.kind=="buy" then F.purchaseTick(j)
    else F.storageTick(j) end
end
