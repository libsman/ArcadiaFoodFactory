local F=ArcadiaFoodFactory
local T=F.T
-- The store quotes packs but accepts item units. Support both payments.
local currencies={[0]=true,[4]=true,[9]=true,[17]=true}
function F.shopOpen(expected)
    if not StoreFrame or not StoreFrame:IsVisible() or StoreFrame_DisableButtons or STOREFRAME_CURRENT_TAB~='SELL' then return false end
    local id=StoreFrame:GetID()
    return type(id)=='number' and id>0 and (not expected or id==expected)
end
local function offer(index)
    local _,n,price,money,available,pack,heap,second,secondType,id=GetStoreSellItemInfo(index)
    if not n or type(id)~='number' or type(price)~='number' or price<0
        or type(pack)~='number' or type(heap)~='number' or heap<1
        or type(available)~='number' or available<0 then return end
    pack=math.max(1,pack)
    if pack~=math.floor(pack) or heap~=math.floor(heap) then return end
    if second~=nil and type(second)~='number' then return end
    local o={index=index,id=id,price=price,money=money,pack=pack,heap=heap,available=available,prices={}}
    if price>0 then if not currencies[money] then return end; o.prices[money]=price end
    second=second or -1
    if second>0 then
        if not currencies[secondType] then return end
        o.prices[secondType]=(o.prices[secondType] or 0)+second
    end
    if not next(o.prices) then return end
    o.second=second; o.secondType=secondType or -1
    return o
end
local function offerSame(a,b)
    if not b then return false end
    for _,k in ipairs({'id','price','money','pack','heap','second','secondType'}) do if a[k]~=b[k] then return false end end
    return true
end

local function cost(o,n)
    local t={}
    for currency,price in pairs(o.prices) do F.add(t,currency,price*(n/o.pack)) end
    return t
end
function F.prepareBuy()
    if not F.idle() then return end
    F.review=nil
    if not F.shopOpen() then F.notify(T("openShop"),"warn") return end
    local stock,free=F.scan()
    local p=F.plan(stock,F.profile)
    p.kind,p.created,p.rev,p.epoch,p.shop="buy",GetTime(),F.revision,F.epoch,StoreFrame:GetID()
    p.rows,p.cost={},{}
    local offers={}
    for i=1,GetStoreSellItems() or 0 do
        local _,name,_,_,_,_,_,_,_,id=GetStoreSellItemInfo(i)
        if name and id and (p.buy[id] or p.short[id]) then
            local o=offer(i)
            if not o or offers[id] then p.block=T("offer") else offers[id]=o end
        end
    end
    local slots=0
    local function quote(id,want)
        local o=offers[id]
        if not o or not want or want<=0 then return end
        local n=math.ceil(want/o.pack)*o.pack
        if n>o.available or o.heap<o.pack then p.block=T("soldOut") end
        local worth=cost(o,n)
        p.rows[#p.rows+1]={o=o,id=id,n=n,cost=worth}
        slots=slots+math.ceil(n/o.heap)
        for k,v in pairs(worth) do F.add(p.cost,k,v) end
    end
    for _,id in ipairs(F.sorted(p.short)) do
        local bag=F.packageFor[id]
        if offers[id] then quote(id,p.short[id])
        elseif bag then quote(bag,p.buy[bag]) end
    end
    for _,e in ipairs(p.entries) do
        if not F.learned(e.r) then p.unknown=true end
    end
    if not p.block then
        if #p.rows==0 then p.block=T("nothingHere")
        elseif not F.canPay(p.cost) then p.block=T("insufficient")
        elseif slots>free then p.block=T("needSlots",slots) end
    end
    F.review=p
    F.notify(p.block or (p.unknown and T("purchaseUnknown") or T("onlyShop")),p.block and "warn" or "info")
    return p
end
local function changed(p)
    return not F.shopOpen(p.shop) or F.epoch~=p.epoch
end
function F.beginBuy()
    if not F.idle() then return end
    local p=F.review
    if not F.ready(p,"buy",F.scan()) or p.block or changed(p) or #p.rows==0 then
        F.review=nil F.notify(T("reviewAgain"),"warn") return
    end
    for _,row in ipairs(p.rows) do
        local current=offer(row.o.index)
        if not offerSame(row.o,current) or current.available<row.n then
            F.review=nil F.notify(T("priceChanged"),"warn") return
        end
    end
    if not F.canPay(p.cost) then F.notify(T("insufficient"),"warn") return end
    F.job={kind="buy",plan=p,rev=F.revision,index=1,received=0}
    F.review=nil
    F.advance()
end
function F.purchaseTick(j)
    local p=j.plan
    if changed(p) then F.finish(T("shopChanged"),"warn") return end
    local stock,free=F.scan()
    if j.pending then
        local wait=j.pending
        local received=(stock[wait.id] or 0)==wait.after
        for k,v in pairs(wait.afterPay) do
            local balance=GetPlayerCurrency(k)
            if type(balance)~="number" or balance>v then received=false end
        end
        if not received then
            if GetTime()-wait.at>30 then F.finish(T("timeout"),"warn") end
            return
        end
        p.stock[wait.id]=wait.after
        j.received=j.received+wait.n
        j.pending=nil
        if j.received==p.rows[j.index].n then j.index=j.index+1 j.received=0 end
    end
    local row=p.rows[j.index]
    if not row then F.finish(T("bought"),"ok") return end
    if not F.same(p.stock,stock) then F.finish(T("changed"),"warn") return end
    local o=offer(row.o.index)
    if not offerSame(row.o,o) then F.finish(T("priceChanged"),"warn") return end
    local n=math.min(row.n-j.received,math.floor(o.heap/o.pack)*o.pack)
    if n<1 or o.available<n then F.finish(T("soldOut"),"warn") return end
    if free<1 then F.finish(T("space"),"warn") return end
    local pay=cost(o,n)
    if not F.canPay(pay) then F.finish(T("insufficient"),"warn") return end
    local balances={}
    for k,v in pairs(pay) do balances[k]=GetPlayerCurrency(k)-v end
    j.pending={id=o.id,n=n,at=GetTime(),after=(stock[o.id] or 0)+n,afterPay=balances}
    F.notify(T("shopping").."  ·  "..j.index.." / "..#p.rows.."  ·  "..n.." × "..F.name(o.id))
    local ok,result=pcall(StoreBuyItem,o.index,n)
    if not ok or result==false then F.finish(T("refused"),"warn") end
end
function F.storeEvent()
    F.epoch=F.epoch+1
    if F.job and F.job.kind=="buy" then F.finish(T("shopChanged"),"warn") end
    if F.review and F.review.kind=="buy" then F.review=nil end
    F.dirty=true
end

-- Native NPC names and zones. Fixed coordinates use normalized map units.
-- A travel book name is a local hint, never a request to travel.
local fend={npc=115410,name="Fend Keth",zone="ZONE_BOULDERWIND",map=7,x=.623,y=.408,place="Boulderwind Village"}
F.sources={
    atlas={npc=129103,name="Georgina Edwards",zone="ZONE_ETERNA_KNOWING",place="Eternal Wisdom"},
    ore=fend,wood=fend,herbs=fend,
    cooking={npc=110992,name="Cooking",zone="ZONE_WAILING MOUNTAINS",place="Logar",map=1,x=.4978,y=.4270},
    alchemy={npc=110993,name="Alchemy",zone="ZONE_WAILING MOUNTAINS",place="Logar",map=1,x=.4522,y=.4118},
    runes={},
    recipes={npc=129102,name="Allana Edwards",zone="ZONE_ETERNA_KNOWING",place="Eternal Wisdom"}
}
F.route={"atlas","ore","wood","herbs","alchemy","cooking","runes","recipes"}
function F.vendorName(key)
    local s=F.sources[key]
    return s.npc and F.text("Sys"..s.npc.."_name",s.name) or T("runeSource")
end
function F.location(key)
    local s=F.sources[key]
    if not s.npc then return T("runeSource") end
    local zone=F.text(s.zone,s.place)
    if s==fend then zone=F.text("ZONE_WEEPING COAST","Weeping Coast").." · "..zone
    elseif s.npc==129103 or s.npc==129102 then zone="Atlantis · "..zone end
    if s.x then zone=zone..string.format("  %.1f / %.1f",100*s.x,100*s.y) end
    return zone
end
function F.bookmarks()
    local t={}
    if not TB_GetActiveBookmarkCount or not TB_GetTeleportInfo then return t end
    for i=1,math.min(TB_GetActiveBookmarkCount() or 0,189) do
        local icon,note,zone,x,y,z,name=TB_GetTeleportInfo(i)
        if icon and icon~=0 and zone and zone>0 then
            local coords=(name or ""):match("%(([^()]*)%)") or ""
            local label=(note and note~="" and note) or name or ("#"..i)
            t[i]={label=label,coords=coords,key=table.concat({zone,x or 0,y or 0,z or 0},"/"),map=zone}
        end
    end
    return t
end
function F.bookmark(key)
    local s=F.sources[key]
    local list=F.points or {}
    if not s.npc then return end
    local ref=F.db.books[s.npc]
    local nearest,dist,named
    for _,point in pairs(list) do
        if ref and ref==point.key then return point,true end
        if s.map and point.map==s.map then
            local x,y=point.coords:match("^%s*(%d+%.?%d*)%s*[,/]%s*(%d+%.?%d*)%s*$")
            if x and y then
                local d=(tonumber(x)-100*s.x)^2+(tonumber(y)-100*s.y)^2
                if d<=1 and (not dist or d<dist) then nearest,dist=point,d end
            elseif s==fend then
                local clean=point.label:lower():gsub("[%s%p]","")
                if clean:find("50mats",1,true) or clean:find("mats50",1,true) or clean:find("mats150",1,true) then named=point end
            end
        end
    end
    return nearest or named,false
end
function F.assign(key)
    local s=F.sources[key]
    if not s.npc then return end
    F.points=F.bookmarks()
    local row=TeleportBook and TeleportBook:IsVisible() and F.points[TeleportBook.select]
    local _,linked=F.bookmark(key)
    if linked then
        F.db.books[s.npc]=nil
        F.notify(T("unlinked"))
    elseif row then
        F.db.books[s.npc]=row.key
        F.notify(T("linked").." · "..row.label,"ok")
    else F.notify(T("choosePoint"),"warn") end
end
function F.map(key)
    local s=F.sources[key]
    if not s.npc then return end
    if not s.map and NpcTrack_SearchNpcByDBID and NpcTrack_GetNpc then
        if (NpcTrack_SearchNpcByDBID(s.npc) or 0)>0 then
            local _,_,map,x,y=NpcTrack_GetNpc(1)
            if type(map)=="number" and map>0 and type(x)=="number" and type(y)=="number"
                and x>0 and x<=1 and y>0 and y<=1 then s.map,s.x,s.y=map,x,y end
        end
    end
    if s.map and WorldMapFrame and SetWorldMapPingPosition and SetWorldMapID then
        AFFWindow:Hide()
        WorldMapFrame:Show()
        SetWorldMapID(s.map)
        SetWorldMapPingPosition(s.map,s.x,s.y)
    else F.notify(T("noMap").."  ·  "..F.location(key),"warn") end
end
