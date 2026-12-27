local F=ArcadiaFoodFactory
local effects={
    [1244042]={"heal","HEAL"},[1244043]={"heal","restoreHP"},[1244044]={"defense","PARRY"},
    [1244045]={"heal","restoreMP"},[1244046]={"defense","HP"},[1244047]={"defense","DEF"},
    [1244048]={"magical","02"},[1244049]={"physical","DMG"},[1244050]={"physical","01"},
    [1244051]={"defense","MDEF"},[1244052]={"magical","MDMG"},[1244059]={"magical","MCRI"},
    [1244060]={"physical","CRI"},[1244061]={"defense","hpmp"},[1244062]={"speed","DPS"},
    [1244063]={"speed","CAST"},[1244064]={"utility","resource"},[200173]={"speed","DPS"},
    [200277]={"utility","attributes"},[200159]={"utility","MOVE"},[200172]={"utility","invisible"},
    [200150]={"defense","noMagic"},[200149]={"defense","noPhys"}
}
function F.effect(r)
    if r.effect=="hpmp" then return F.text("SC_SKILLTIPS_HP","HP").." + "..F.text("SC_SKILLTIPS_MP","MP") end
    return F.text("SC_SKILLTIPS_"..r.effect,F.T(r.effect))
end
F.materials,F.tracked,F.recipes,F.packageFor,F.items={},{},{},{},{}
local order,depth={},{}
local function include(id)
    if depth[id] then return depth[id] end
    F.materials[id],F.tracked[id]=true,true
    local v=F.refine[id]
    depth[id]=v and include(v.input)+1 or 0
    order[#order+1]=id
    return depth[id]
end
for _,r in ipairs(F.foods) do
    r.category,r.effect=unpack(effects[r.id])
    r.skill=r.profession=="Alchemy" and "ALCHEMY" or "COOK"
    r.atlas=r.level==100
    F.tracked[r.id],F.names[r.id],F.items[r.id],F.recipes[r.id]=true,r.name,r,r
    for _,v in ipairs(r.parts) do include(v.id) end
end
table.sort(order,function(a,b)
    if depth[a]~=depth[b] then return depth[a]>depth[b] end
    return a<b
end)
for id,r in pairs(F.refine) do
    r.parts={{id=r.input,count=r.count}}
    F.recipes[id]=r
end
for bag,v in pairs(F.bags) do
    F.packageFor[v.item]=bag
    F.materials[bag],F.tracked[bag]=true,true
end
function F.scan(withSlots)
    local stock,slots,free={}, {}, 0
    for page=1,12 do
        local rented,remaining
        if GetBagPageLetTime then rented,remaining=GetBagPageLetTime(page) end
        if not rented or (type(remaining)=="number" and remaining>=0) then
            for pos=(page-1)*30+1,page*30 do
                local slot,icon,name,n,locked,_,id=GetBagItemInfo(pos)
                if type(slot)=="number" and slot>0 then
                    local empty=(not name or name=="") and (not icon or icon=="")
                    if empty and not locked then free=free+1 end
                    if not empty and F.tracked[id] and n and n>0 then F.add(stock,id,n) end
                    if withSlots and (empty or (name and name~="" and F.materials[id])) then
                        local row={slot=slot,n=0,locked=locked}
                        if not empty then row.id=id row.n=n row.link=GetBagItemLink(slot) end
                        slots[#slots+1]=row
                    end
                end
            end
        end
    end
    return stock,free,slots
end

-- Reserve one shared pool per plan. Work from finished ingredients downwards.
-- A bag is needed only if all loose materials below it cannot cover demand.
-- No stored item is counted in a live craft or a shop order.
local function allocate(p,source)
    local needs=F.copy(p.needs)
    for _,id in ipairs(order) do
        local need=needs[id] or 0
        if need>0 then
            local inBag=math.min(p.stock[id] or 0,need)
            need=need-inBag
            F.add(p.use,id,inBag)
            if source and need>0 then
                local n=math.min(need,source[id] or 0)
                F.add(p.pull,id,n)
                need=need-n
            end
            local recipe=F.refine[id]
            local bag=F.packageFor[id]
            if need>0 and bag then
                -- All packaged tiers have exactly one raw, non-packaged child.
                local raw=recipe.input
                local avail=(p.stock[raw] or 0)+(source and source[raw] or 0)
                local shortage=math.max(0,need-math.floor(avail/recipe.count))
                local unit=F.bags[bag].count
                local packs=math.ceil(shortage/unit)
                if packs>0 then
                    local own=math.min(packs,p.stock[bag] or 0)
                    local stored=math.min(packs-own,source and source[bag] or 0)
                    F.add(p.open,bag,own+stored)
                    F.add(p.pull,bag,stored)
                    F.add(p.buy,bag,packs-own-stored)
                    F.add(p.short,id,math.max(0,shortage-(own+stored)*unit))
                    need=math.max(0,need-packs*unit)
                end
            end
            if need>0 then
                if recipe then
                    p.refining[id]=need
                    F.add(needs,recipe.input,need*recipe.count)
                else
                    F.add(p.short,id,need)
                    F.add(p.buy,id,need)
                end
            end
        end
    end
    p.ingredients=needs
    return p
end
function F.plan(stock,profile,source,one,count)
    local p={stock=stock,needs={},short={},refining={},buy={},open={},pull={},use={},
        entries={},selected=0,reached=0,batches=0,goal=0,filled=0,variable=false}
    for _,r in ipairs(F.foods) do
        local goal=F.target(r,profile)
        if (one==r) or (not one and profile.enabled[r.id] and goal>0) then
            local have=stock[r.id] or 0
            local n=count or math.ceil(math.max(0,goal-have)/(r.minYield or r.yield))
            p.selected=p.selected+1
            p.goal=p.goal+goal
            p.filled=p.filled+math.min(have,goal)
            if n>0 then
                p.entries[#p.entries+1]={r=r,target=goal,batches=n,have=have}
                p.batches=p.batches+n
                if r.minYield and r.minYield~=r.yield then p.variable=true end
                for _,v in ipairs(r.parts) do F.add(p.needs,v.id,n*v.count) end
            else p.reached=p.reached+1 end
        end
    end
    return allocate(p,source)
end
function F.firstRefine(p)
    for i=#order,1,-1 do
        local id=order[i]
        if p.refining[id] then return F.refine[id],p.refining[id] end
    end
end
function F.source(id)
    if F.bags[id] then
        local k=F.refine[F.bags[id].item].skill
        return k=="MINING" and "ore" or k=="LUMBERING" and "wood" or "herbs"
    end
    if id>=1244037 and id<=1244041 then return "atlas" end
    if id>=201951 and id<=201953 then return "alchemy" end
    if id==203420 or id==203423 then return "cooking" end
    if id==200855 or id==200852 then return "runes" end
    if F.packageFor[id] then return F.source(F.packageFor[id]) end
    if F.refine[id] then return F.source(F.refine[id].input) end
end
function F.bagHint(p)
    local ids=F.sorted(p.open)
    if #ids==0 then return end
    local text=F.T("manual",p.open[ids[1]],F.name(ids[1]))
    if #ids>1 then text=text.."  (+"..(#ids-1)..")" end
    return text
end
