local F=ArcadiaFoodFactory
local T=F.T
local function focusedChest()
    local focus=Houses_GetFocusFurnishingID and Houses_GetFocusFurnishingID()
    local one,n=nil,0
    for i=1,DF_HouseStorageFrameMax or 5 do
        local v=_G["HouseStorageFrame_"..i]
        if v and v:IsVisible() and v.DBID then
            if focus and (v.DBID==focus or v.FurnishingID==focus) then return v end
            one,n=v,n+1
        end
    end
    if n==1 then return one end
end
function F.storageFrame(kind)
    if kind=="bank" then
        if BankFrame and BankFrame:IsVisible() then return BankFrame,0 end
    elseif kind=="chest" then
        local v=focusedChest()
        if v then return v,v.DBID end
    end
end
local function stamp()
    local d=GetServerDate and GetServerDate()
    local t=GetServerTime and GetServerTime()
    return tostring(d or "").." "..tostring(t or "")
end
function F.storage(kind,remember)
    local f,key=F.storageFrame(kind)
    if not f then return end
    local bank=kind=="bank"
    local total,label
    if bank then total=GetBankNumItems()
    else total,label=Houses_GetItemInfo(key,-1) end
    if type(total)~="number" or total<1 or total>1000 then return end
    local s={frame=f,key=key,kind=kind,label=label or T(kind),stock={},slots={},empty=0}
    for i=1,total do
        if not bank or not IsSlotOpen or IsSlotOpen(i) then
            local icon,name,n,locked
            if bank then icon,name,n,locked=GetBankItemInfo(i)
            else icon,name,n,locked=Houses_GetItemInfo(key,i) end
            if name and name~="" then
                local link
                if bank then link=GetBankItemLink(i) else link=Houses_GetItemLink(key,i) end
                local hex=type(link)=="string" and link:match("item:(%x+)")
                local id=hex and tonumber(hex,16)
                if not id or not n or n<1 then return end
                if F.materials[id] then
                    F.add(s.stock,id,n)
                    s.slots[#s.slots+1]={id=id,n=n,slot=i,link=link,locked=locked}
                end
            elseif not icon or icon=="" then
                s.slots[#s.slots+1]={slot=i,n=0,locked=locked}
                if not locked then s.empty=s.empty+1 end
            end
        end
    end
    local again,now=F.storageFrame(kind)
    if again~=f or now~=key then return end
    if remember then
        F.db.recent[kind]={label=s.label,time=stamp(),stock=F.copy(s.stock)}
    end
    return s
end

-- Ignore the creation timestamp and instance serial only. Reward/personal
-- flags and all other fields have to match before filling an existing stack.
local function signature(link)
    return (link:gsub("^(|Hitem:%x+ %x+ )%x+( %x+ %x+ %x+ %x+ %x+ %x+ %x+ %x+ )%x+( %x+ %x+|h)", "%1-%2-%3"))
end
local function fits(src,dst)
    if src.id~=dst.id or not src.link or not dst.link then return false end
    if signature(src.link)~=signature(dst.link) then return false end
    if GetItemTradeState then
        local a,b=GetItemTradeState(src.link),GetItemTradeState(dst.link)
        if a~=b then return false end
    end
    return true
end
local function place(src,dest)
    local max=tonumber(GetObjectInfo(src.id,"maxheap")) or 1
    local empty,locked
    for _,v in ipairs(dest) do
        if v.locked then
            if not v.id or v.id==src.id then locked=true end
        elseif not v.id then empty=empty or v
        elseif v.n<max and fits(src,v) then return v,max-v.n end
    end
    return empty,math.max(max,src.n),locked
end
function F.prepareMove(kind,mode)
    if not F.idle() then return end
    F.review=nil
    if mode~="get" and mode~="put" and mode~="needed" then return end
    local s=F.storage(kind,true)
    if not s then F.notify(T("openStorage"),"warn") return end
    local stock=F.scan()
    local src=mode=="put" and stock or s.stock
    local left={}
    if mode=="needed" then
        local want=F.plan(stock,F.profile,nil)
        if next(want.short) then
            -- Only consider chains that actually lack stock. Include raw
            -- materials below the tier quoted as bags by a merchant.
            local allowed={}
            for out in pairs(want.needs) do
                local id,short=out,false
                while id do
                    if want.short[id] then short=true break end
                    id=F.refine[id] and F.refine[id].input
                end
                id=out
                while short and id do
                    allowed[id]=s.stock[id]
                    local bag=F.packageFor[id]
                    if bag then allowed[bag]=s.stock[bag] end
                    id=F.refine[id] and F.refine[id].input
                end
            end
            local withStock=F.plan(stock,F.profile,allowed)
            -- Neither source supports splitting. Include the last whole stack.
            local lack=F.copy(withStock.pull)
            for _,r in ipairs(s.slots) do
                if r.id and (lack[r.id] or 0)>0 then
                    F.add(left,r.id,r.n)
                    lack[r.id]=lack[r.id]-r.n
                end
            end
        end
    else
        for id,n in pairs(src) do if F.materials[id] then left[id]=n end end
    end
    if not next(left) then F.notify(T("nothingMove"),"info") return end
    F.review={kind="move",mode=mode,rev=F.revision,created=GetTime(),stock=stock,s=s,left=left}
    F.notify(mode=="needed" and T("whole") or T("onlyMats"))
    return F.review
end
local function current(p)
    local f,key=F.storageFrame(p.s.kind)
    return f and f==p.s.frame and key==p.s.key
end
function F.beginMove()
    if not F.idle() then return end
    local p=F.review
    if not F.ready(p,"move",F.scan()) or not current(p) then F.review=nil F.notify(T("reviewAgain"),"warn") return end
    local s=F.storage(p.s.kind)
    if not s or not F.same(s.stock,p.s.stock) then F.review=nil F.notify(T("reviewAgain"),"warn") return end
    F.job={kind="move",plan=p,rev=F.revision,moves=0,left=F.copy(p.left)}
    F.review=nil
    F.advance()
end
local function failed(k)
    F.finish(T(k),"warn")
end
local function request(p,j,src,dst,n)
    local put=p.mode=="put"
    local function pick(v,bag)
        if bag then PickupBagItem(v.slot)
        elseif p.s.kind=="bank" then PickupBankItem(v.slot)
        else Houses_PickupItem(p.s.key,v.slot) end
    end
    j.pending={id=src.id,delta=put and -n or n,at=GetTime()}
    local ok=pcall(function()
        pick(src,put)
        if not CursorHasItem() or not current(p) then error("pickup") end
        pick(dst,not put)
    end)
    if CursorHasItem() and (put or current(p)) then pcall(pick,src,put) end
    if not ok or CursorHasItem() then failed("cursor") return end
    F.notify(T(p.mode).."  ·  "..n.." × "..F.name(src.id))
end
function F.storageTick(j)
    local p=j.plan
    if not current(p) then failed("closed") return end
    local s=F.storage(p.s.kind)
    local bag,_,slots=F.scan(true)
    local pending=j.pending
    if pending then
        local id=pending.id
        if s and not CursorHasItem() and (bag[id] or 0)-(p.stock[id] or 0)==pending.delta
            and (s.stock[id] or 0)-(p.s.stock[id] or 0)==-pending.delta then
            p.stock[id],p.s.stock[id]=bag[id],s.stock[id]
            j.left[id]=j.left[id]-math.abs(pending.delta)
            j.pending=nil
            j.moves=j.moves+1
            j.wait=nil
        else
            if GetTime()-pending.at>10 then failed("timeout") end
            return
        end
    end
    if not s then failed("closed") return end
    if not F.same(p.stock,bag) or not F.same(p.s.stock,s.stock) then failed("changed") return end
    if CursorHasItem() then failed("cursor") return end
    if F.sum(j.left)==0 then
        F.storage(p.s.kind,true)
        F.finish(T("moved",j.moves),"ok")
        return
    end
    local from=p.mode=="put" and slots or s.slots
    local dest=p.mode=="put" and s.slots or slots
    local locked=false
    for _,src in ipairs(from) do
        if src.id and (j.left[src.id] or 0)>0 then
            if src.locked then locked=true
            else
                if not src.link or src.n>j.left[src.id] then failed("changed") return end
                local dst,room,wait=place(src,dest)
                if dst then request(p,j,src,dst,math.min(src.n,room)) return end
                if wait then locked=true end
            end
        end
    end
    if not locked then failed("full") return end
    j.wait=j.wait or GetTime()
    if GetTime()-j.wait>10 then failed("timeout") end
end
