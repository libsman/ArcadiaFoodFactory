local F=ArcadiaFoodFactory
local T=F.T

function F.learned(r)
    if not OwnedRecipe then return false end
    local v=OwnedRecipe(r.recipe)
    return v~=nil and v~=false and v~=0
end

-- Cache coordinates in the recipe book, never the transient "can use" flag.
-- The client can list several recipes for the same output (ore or sand).
local function indexBook()
    local t={}
    for skill=1,GetCraftItemList() or 0 do
        for sub=1,GetCraftSubType(skill,-1) or 0 do
            for i=1,GetCraftItem(skill,sub,-1) or 0 do
                local _,_,_,guid,_,_,_,_,_,known=GetCraftItem(skill,sub,i)
                if guid and known~=false then
                    local _,_,_,_,_,id=GetCraftItemInfo(guid)
                    id=tonumber(id)
                    if F.recipes[id] then
                        t[id]=t[id] or {}
                        table.insert(t[id],{skill,sub,i})
                    end
                end
            end
        end
    end
    F.book=t
end
local function candidate(r,ref)
    local _,_,_,guid,_,_,can=GetCraftItem(unpack(ref))
    if not guid then return nil,T("bookMissing") end
    local _,_,_,_,_,id=GetCraftItemInfo(guid)
    if tonumber(id)~=r.id then return nil,T("bookMissing") end
    local n,tool,fee,cur=GetCraftRequestItem(guid,-1)
    if n~=#r.parts then return nil,T("recipeChanged") end
    local parts={}
    for _,v in ipairs(r.parts) do parts[v.id]=v.count end
    for i=1,n do
        local id,_,_,_,amount=GetCraftRequestItem(guid,i)
        id=tonumber(id)
        if not id or not parts[id] or parts[id]~=tonumber(amount) then return nil,T("recipeChanged") end
        parts[id]=nil
    end
    fee=tonumber(fee) or 0
    cur=fee>0 and (tonumber(cur) or 0) or 0
    if fee<0 or (cur~=0 and cur~=4 and cur~=9 and cur~=17) then return nil,T("priceChanged") end
    local skill=GetPlayerCurrentSkillValue and GetPlayerCurrentSkillValue(r.skill)
    local c={guid=guid,fee=fee,cur=cur,skill=skill,tool=tool,can=can==true}
    if type(skill)=="number" and skill<r.level then return c,F.skill(r) end
    if tool and tool~="" and IsCraftToolNearby and not IsCraftToolNearby(guid) then
        return c,tool
    end
    if not c.can then return c,T("unavailable") end
    return c
end
function F.recipe(r)
    if not F.learned(r) then return nil,T("unlearned") end
    if not F.book then indexBook() end
    local fallback,issue
    for _,ref in ipairs(F.book[r.id] or {}) do
        local c,reason=candidate(r,ref)
        if c and not reason then return c end
        if c or not issue then fallback,issue=c,reason end
    end
    if not fallback then F.book=nil end
    return fallback,issue or T("bookMissing")
end
function F.check(p,free)
    p.cost,p.live,p.errors={},{},{}
    local function verify(r,n)
        local c,reason=F.recipe(r)
        p.live[r.id]=c
        if c then F.add(p.cost,c.cur,c.fee*n) else p.unknownFee=true end
        if reason then
            p.errors[r.id]=reason
            p.problem=p.problem or (F.name(r.id).." · "..reason)
        end
    end
    for _,e in ipairs(p.entries) do verify(e.r,e.batches) end
    for _,id in ipairs(F.sorted(p.refining)) do verify(F.refine[id],p.refining[id]) end
    if p.selected==0 then p.block=T("pick")
    elseif p.batches==0 then p.block=T("reached")
    elseif next(p.open) then p.block=F.bagHint(p)
    elseif next(p.buy) then p.block=T("missing")
    elseif p.problem then p.block=p.problem
    elseif free<1 then p.block=T("space")
    elseif not F.canPay(p.cost) then p.block=T("insufficient") end
    p.rev,p.created=F.revision,GetTime()
    return p
end
function F.prepareCraft()
    if not F.idle() then return end
    local stock,free=F.scan()
    F.book=nil
    local p=F.check(F.plan(stock,F.profile),free)
    F.review=p
    p.kind="craft"
    if p.block then F.notify(p.block,p.batches>0 and "warn" or "info") end
    return p
end
function F.ready(p,kind,stock)
    return p and p==F.review and p.kind==kind and p.rev==F.revision
        and GetTime()-p.created<=180 and F.same(p.stock,stock)
end
function F.beginCraft()
    if not F.idle() then return end
    local p=F.review
    local stock,free=F.scan()
    if not F.ready(p,"craft",stock) then
        local nextPlan=F.prepareCraft()
        if nextPlan and not nextPlan.block then F.notify(T("reviewAgain"),"warn") end
        return
    end
    if p.block then
        local updated=F.prepareCraft()
        if updated and not updated.block then F.notify(T("reviewAgain"),"info") end
        return
    end
    local fresh=F.check(F.plan(stock,F.profile),free)
    if fresh.block then F.notify(fresh.block,"warn") F.review=nil return end
    for id,row in pairs(fresh.live) do
        local old=p.live[id]
        if not old or old.fee~=row.fee or old.cur~=row.cur then
            F.notify(T("priceChanged"),"warn") F.review=nil return
        end
    end
    F.job={kind="craft",plan=p,rev=F.revision,index=1,done=0,used=0,left=F.copy(p.refining)}
    F.review=nil
    F.advance()
end
local function failed(reason)
    F.finish(reason,"warn")
end
local function confirmed(p,stock)
    local r=p.r
    if (stock[r.id] or 0)<(p.before[r.id] or 0)+(r.minYield or r.yield)*p.n then return false end
    for _,v in ipairs(r.parts) do
        if (stock[v.id] or 0)>(p.before[v.id] or 0)-v.count*p.n then return false end
    end
    return true
end
function F.craftTick(j)
    local stock,free=F.scan()
    local pending=j.pending
    if pending then
        if not confirmed(pending,stock) then
            if GetTime()-pending.at>60 then failed(T("timeout")) end
            return
        end
        if not pending.r.input then
            j.done=j.done+1
            j.used=j.used+1
        end
        j.pending=nil
        F.dirty=true
    end
    local e=j.plan.entries[j.index]
    while e and (stock[e.r.id] or 0)>=e.target do
        j.index,j.used=j.index+1,0
        e=j.plan.entries[j.index]
    end
    if not e then F.finish(T("reached"),"ok") return end
    if (CoACrafting and CoACrafting.state) or (CoARuneCraft and CoARuneCraft.state) then
        failed(T("busy")) return
    end
    if j.used>=e.batches then failed(T("changed")) return end
    if free<1 then failed(T("space")) return end
    -- Refine just enough for the next request. Variable yield never causes
    -- all ingredients to be processed in advance.
    local step=F.plan(stock,F.profile,nil,e.r,1)
    if next(step.open) or next(step.buy) then failed(F.bagHint(step) or T("missing")) return end
    local r,n=F.firstRefine(step)
    if r then
        n=math.min(20,n)
        if (j.left[r.id] or 0)<n then failed(T("changed")) return end
        j.left[r.id]=j.left[r.id]-n
    else r,n=e.r,1 end
    local c,reason=F.recipe(r)
    if reason then failed(F.name(r.id).." · "..reason) return end
    local prev=j.plan.live[r.id]
    if not prev or prev.cur~=c.cur or prev.fee~=c.fee then failed(T("priceChanged")) return end
    if c.fee>0 and not F.canPay({[c.cur]=c.fee*n}) then failed(T("insufficient")) return end
    for _,v in ipairs(r.parts) do
        if (stock[v.id] or 0)<v.count*n then failed(T("missing")) return end
    end
    j.pending={r=r,n=n,at=GetTime(),before=stock}
    F.notify(T(r.input and "refining" or "crafting").."  ·  "..F.name(r.id).."  ·  "..(stock[e.r.id] or 0).." / "..e.target)
    local ok,result=pcall(CreateCraftItem,c.guid,n,0)
    if not ok or result==false then failed(T("refused")) end
end
