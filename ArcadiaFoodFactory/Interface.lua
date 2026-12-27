local F=ArcadiaFoodFactory
local T=F.T
local U={tab=1,filter=1,skip=0,offset=0,mode="order",storage="bank",needs=true}
F.ui=U
local tabs={"overview","craft","shopping","storage","settings"}
local filters={"all","selected","low","favorites","known","atlas","classic","physical","magical","speed","defense","heal","utility","clear"}
local colors={
    white={1,.975,.902},gold={1,.814,.355},soft={.79,.766,.69},
    muted={.71,.692,.635},warn={1,.687,.34},bad={1,.48,.42},
    ok={.426,.905,.66},info={.597,.848,.947},line={.245,.213,.171},
    selected={.123,.246,.235},odd={.107,.098,.086},even={.084,.079,.07}
}
local function g(n) return _G["AFF"..n] end
local function show(n,v)
    if v then g(n):Show() else g(n):Hide() end
end
local function tint(n,c) g(n):SetColor(unpack(colors[c])) end
local function label(n,text,c,size)
    local f=g(n)
    f:SetText(tostring(text or ""))
    if f.SetFontSize then f:SetFontSize(size or 12) end
    tint(n,c or "white")
end
local function button(n,text,enabled,visible)
    local f=g(n)
    if visible==false then f:Hide() return end
    f:SetText(tostring(text or ""))
    f:SetEnable(enabled~=false and (not F.job or n=="Stop"))
    f:Show()
end
local function bar(n,track,num,total,w)
    local ratio=math.max(0,math.min(1,num/math.max(1,total)))
    show(track,total>0)
    show(n,num>0 and total>0)
    if num>0 and total>0 then
        g(n):SetSize(math.max(1,math.floor(w*ratio)),4)
        tint(n,ratio>=1 and "ok" or "gold")
    end
end
local function icon(n,id)
    if id then g(n.."Icon"):SetFile(F.art(id)) end
    show(n.."Icon",id)
    show(n.."Edge",id)
end
local function amount(n,goal) return n.." / "..goal end
local function selected(id) return F.profile.enabled[id] and F.target(F.items[id])>0 end
local function setHero(id,title,info)
    U.hero=id
    icon("Hero",id)
    label("HeroTitle",title,"gold",15)
    label("HeroSub",info,"white",12)
end
local function setFooter(primary,secondary,enabled,second)
    button("Primary",primary,enabled,not F.job and primary~=nil)
    button("Secondary",secondary,second,not F.job and secondary~=nil)
    button("Stop",T("stop"),true,F.job~=nil)
end
local function options(a,b,onA,onB)
    button("Option1",a,onA,a~=nil)
    button("Option2",b,onB,b~=nil)
end
local function status(text,color)
    label("Status",F.notice or text,F.notice and F.tone or color or "white",12)
end
local function updateInput(k,value)
    if U.edited~=k and g(k):GetText()~=tostring(value) then
        U.internal=true
        g(k):SetText(tostring(value))
        U.internal=false
    end
end
local function row(t)
    U.rows[#U.rows+1]=t
    if t.key==U.item then U.selected=t end
end
local function details(t) U.parts[#U.parts+1]=t end
local function defaultSelection()
    if not U.selected then
        U.selected=U.rows[U.skip+1] or U.rows[1]
        U.item=U.selected and U.selected.key
        U.offset=0
    end
    return U.selected
end
local function heroEmpty()
    setHero(1244049,T("nothing"),T("adjust"))
    label("Hint","")
    options(nil,nil)
end
local function paintRows()
    local n=#U.rows
    U.skip=math.min(U.skip,math.max(0,math.floor((n-1)/8)*8))
    for i=1,8 do
        local v=U.rows[U.skip+i]
        local q="Row"..i
        show(q,v)
        show("Tick"..i,v and v.tick~=nil)
        if v then
            local active=U.selected==v
            tint("Shade"..i,active and "selected" or i%2==1 and "odd" or "even")
            show("Accent"..i,active)
            icon(q,v.id)
            label("RowTitle"..i,v.title or F.name(v.id),active and "gold" or "white",13)
            label("RowSub"..i,v.sub,v.tint or "soft",12)
            label("RowValue"..i,v.value,v.color or "gold",12)
            label("Index"..i,v.index,"soft")
            show("Star"..i,v.star)
            if v.tick~=nil then
                local tick=g("Tick"..i)
                local level=g(q):GetFrameLevel()+2
                if tick:GetFrameLevel()~=level then tick:SetFrameLevel(level) end
                tick:SetChecked(v.tick)
            end
            bar("Fill"..i,"Track"..i,v.have or 0,v.total or 0,87)
        end
    end
    label("ListEmpty",n==0 and (U.empty or T("nothing")) or "","soft",13)
    local pos=n==0 and "0" or (U.skip+1).."–"..math.min(n,U.skip+8).." / "..n
    label("Page",pos,"soft")
    button("Prev",T("back"),U.skip>0)
    button("Next",T("next"),U.skip+8<n)
end
local function paintParts()
    local n=#U.parts
    U.offset=math.max(0,math.min(U.offset,n-6))
    if n>6 then label("PartCount",(U.offset+1).."–"..(U.offset+6).." / "..n.."  ·  "..T("wheel"),"gold",11) end
    for i=1,6 do
        local v=U.parts[U.offset+i]
        local q="Part"..i
        show(q,v)
        if v then
            icon(q,v.id)
            label(q.."Name",v.title or F.name(v.id),v.tint or "white",12)
            label(q.."Qty",v.value,v.color or "gold",12)
        end
    end
end
local accents={}
local function letters(s)
    local list={}
    for token in s:gmatch("[\194-\244][\128-\191]+") do list[#list+1]=token end
    return list
end
local small=letters("äöüéèêëàâîïôùûçñáíóúąęćłńśźżşğабвгдеёжзийклмнопрстуфхцчшщъыьэюя")
for i,v in ipairs(letters("ÄÖÜÉÈÊËÀÂÎÏÔÙÛÇÑÁÍÓÚĄĘĆŁŃŚŹŻŞĞАБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ")) do accents[v]=small[i] end
accents["İ"]="i"
local function normalize(s)
    return (s:lower():gsub("[\194-\244][\128-\191]+",accents):gsub("[%s%p]",""))
end
local aliases={DMG="pdmg pdamage",MDMG="mdmg mdamage",["01"]="patk patt",["02"]="matk matt",DPS="atkspeed attackspeed"}
local function filter(r)
    local n=U.filter
    local id=r.id
    if n==2 and not selected(id) then return end
    if n==3 and (not selected(id) or (U.stock[id] or 0)>=F.target(r)) then return end
    if n==4 and not F.db.stars[id] then return end
    if n==5 and not F.learned(r) then return end
    if n==6 and not r.atlas then return end
    if n==7 and r.atlas then return end
    if n>=8 and r.category~=filters[n] then return end
    local term=normalize(AFFSearch:GetText() or "")
    if term=="" then return true end
    local text=F.name(id).." "..F.effect(r).." "..F.skill(r).." "..T(r.category).." "..(aliases[r.effect] or "").." "..r.name
    return normalize(text):find(term,1,true)
end
local function overview(p)
    local stock=U.stock
    label("LeftTitle",T("search"),"gold")
    button("Filter",T(filters[U.filter]))
    for _,r in ipairs(F.foods) do
        if filter(r) then
            local id=r.id
            local have,goal=stock[id] or 0,F.target(r)
            local learned=F.learned(r)
            row{key=id,id=id,r=r,value=amount(have,goal),sub=learned and F.effect(r) or T("unlearned"),
                tint=learned and "muted" or "warn",tick=F.profile.enabled[id]==true,star=F.db.stars[id],
                have=have,total=goal,color=goal==0 and "muted" or have>=goal and "ok" or "gold"}
        end
    end
    status(T("total",p.reached,p.selected).."    ·    "..T("freeBag",U.free),"soft")
    setFooter(T("review"),T("shopping"),true,true)
    local v=defaultSelection()
    if not v then heroEmpty() return end
    local r,id=v.r,v.id
    local star=F.db.stars[id]
    show("Favorite",true)
    AFFFavIcon:SetAlpha(star and 1 or .42)
    local known=F.learned(r)
    setHero(id,F.name(id),F.effect(r).."    ·    "..(r.atlas and T("atlas") or T("classic")))
    local goal=F.target(r)
    local n=math.ceil(math.max(0,goal-(stock[id] or 0))/(r.minYield or r.yield))
    local profession=F.skill(r)
    if known then
        local summary=n>0 and T("steps",n) or T(goal>0 and "ready" or "paused")
        label("Info",profession.."    ·    "..T("learned").."    ·    "..summary,"ok")
    else
        local source=r.atlas and F.vendorName("recipes") or
            ((id==200149 or id==200150) and T("itemShop") or T("inspectRecipe"))
        label("Info",profession.."    ·    "..T("unlearned").."  ·  "..source,"warn")
    end
    for _,k in ipairs({"Target","TargetLabel","Apply","Reset"}) do show(k,true) end
    label("TargetLabel",T("target"),"gold")
    updateInput("Target",goal)
    button("Apply",T("save"))
    button("Reset",T("standard"),F.profile.overrides[id]~=nil)
    local count=math.max(1,n)
    label("PartTitle",n==0 and T("perBatch") or T(r.minYield and "maxIngredients" or "ingredients"),"gold")
    label("PartCount",T("haveNeed"),"soft",11)
    for _,part in ipairs(r.parts) do
        local available=stock[part.id] or 0
        local need=count*part.count
        details{id=part.id,value=amount(available,need),color=available>=need and "ok" or "warn",source=F.source(part.id)}
    end
    options(known and T("recipe") or T("source"),T("showMats"))
end

local function listHead(title,filterLabel,valid)
    label("LeftTitle",title,"gold",13)
    button("Filter",filterLabel,valid,filterLabel~=nil)
end
local function listMaterial(map,caption,shade)
    for _,id in ipairs(F.sorted(map)) do
        row{key=caption..id,id=id,sub=caption,value="× "..map[id],color=shade,manual=map==U.plan.open}
    end
end
local function needList(t)
    for _,id in ipairs(F.sorted(t)) do
        details{id=id,value="× "..t[id],source=F.source(id)}
    end
end
local function craft(p)
    local problem=next(p.open) or next(p.buy)
    local blocked=problem and U.mode~="queue"
    listHead(T(blocked and "prepare" or "order"),problem and T(blocked and "order" or "prepare") or nil)
    U.empty=T(p.selected==0 and "pick" or "reached")
    if blocked then
        listMaterial(p.open,T("unpack"),"warn")
        listMaterial(p.buy,T("buyMissing"),"gold")
    elseif p.batches==0 then
        for _,r in ipairs(F.foods) do
            if selected(r.id) then
                local have,goal=U.stock[r.id] or 0,F.target(r)
                row{key=r.id,id=r.id,r=r,sub=F.effect(r),have=have,total=goal,value=amount(have,goal),color="ok"}
            end
        end
    else
        for _,e in ipairs(p.entries) do
            local r=e.r
            local msg=p.errors and p.errors[r.id]
            row{key=r.id,id=r.id,r=r,sub=msg or F.skill(r).." · "..T("steps",e.batches),
                have=e.have,total=e.target,value=amount(e.have,e.target),tint=msg and "warn" or "soft"}
        end
    end
    local v=defaultSelection()
    if blocked and v then
        local id=v.id
        local key=F.source(id)
        local b=F.bags[id]
        local manual=v.manual and p.open[id]
        setHero(id,F.name(id),manual and T("inBag",U.stock[id] or 0) or F.vendorName(key))
        label("Info",manual and T("openThenCraft") or F.location(key),"info")
        label("Summary",b and (b.count.." × "..F.name(b.item).."  ·  "..T("perBag")) or T(key),"white")
        label("PartTitle",T("usedBy"),"gold")
        for _,e in ipairs(p.entries) do
            for _,part in ipairs(e.r.parts) do
                local x=part.id
                while x do
                    if x==id or (b and b.item==x) then
                        details{id=e.r.id,value=amount(e.have,e.target),food=true}
                        break
                    end
                    x=F.refine[x] and F.refine[x].input
                end
            end
        end
        options(T("shopping"),T("storage"))
    elseif v and p.batches==0 then
        setHero(v.id,F.name(v.id),F.effect(v.r))
        label("Info",T("reached"),"ok",13)
        label("Summary",T("total",p.reached,p.selected).."    ·    "..T("freeBag",U.free),"soft")
        label("PartTitle",T("perBatch"),"gold")
        for _,part in ipairs(v.r.parts) do details{id=part.id,value="× "..part.count,source=F.source(part.id)} end
        options(T("recipe"),T("showMats"))
    elseif v then
        local r=v.r
        setHero(v.id,F.name(v.id),F.skill(r).."   ·   "..F.effect(r))
        local cost=p.cost and not p.unknownFee and (next(p.cost) and (T("fees").."  "..F.cost(p.cost)) or T("free"))
        label("Info",T("total",p.reached,p.selected).."    ·    "..T("steps",p.batches)..
            (cost and ("\n"..cost) or ""),"white")
        local notes={}
        if p.variable then notes[#notes+1]=T("variable") end
        if next(p.refining) then notes[#notes+1]=T("autoRefine",F.sum(p.refining)) end
        label("Summary",p.problem or table.concat(notes,"\n"),p.problem and "warn" or "info",11)
        label("PartTitle",T("ingredients"),"gold")
        label("PartCount",T("haveNeed"),"soft",11)
        for _,part in ipairs(r.parts) do
            local have,need=U.stock[part.id] or 0,part.count*math.ceil((v.total-v.have)/(r.minYield or r.yield))
            local auto=not problem and have<need and p.refining[part.id]
            details{id=part.id,value=auto and T("autoQty",need-have) or amount(have,need),
                color=auto and "info" or have>=need and "ok" or "warn",source=F.source(part.id)}
        end
        options(T("recipe"),T("showMats"))
    else
        setHero(1244049,T("craft"),T("total",p.reached,p.selected))
        label("Hint",U.empty,"soft",14)
        options(nil,nil)
    end
    local ready=not p.block and not problem and p.batches>0
    status(p.block or (ready and T("craftReady") or U.empty),ready and "ok" or "warn")
    if p.batches==0 then
        if p.selected>0 and (not F.notice or F.notice==T("reached")) then
            label("Status",F.profileName(F.db.current).."    ·    "..amount(F.number(p.filled),F.number(p.goal)),"ok")
        end
        setFooter(T("overview"),T("storage"))
    else setFooter(T("allCraft"),T("refresh"),true) end
end
local vendorIcon={ore=207357,wood=200409,herbs=207370,atlas=1244037,cooking=203423,alchemy=201951,runes=200855,recipes=1244049}
local function shopping(p)
    local review=F.review
    local quoting=review and review.kind=="buy"
    local groups={}
    for _,k in ipairs(F.route) do groups[k]={} end
    for id,n in pairs(p.buy) do groups[F.source(id)][id]=n end
    for _,entry in ipairs(p.entries) do
        if entry.r.atlas and not F.learned(entry.r) then groups.recipes[entry.r.id]=1 end
    end
    if quoting then
        listHead(T("thisShop"),T("back"))
        for _,line in ipairs(review.rows) do
            row{key=line.id,id=line.id,value="× "..line.n,sub=F.cost(line.cost)}
        end
        local v=defaultSelection()
        local currency=next(review.cost) and F.cost(review.cost) or "—"
        setHero(v and v.id or 1244037,T("reviewBuy"),T("thisShop"))
        label("Info",T("totalCost").."   "..currency,"gold",13)
        local wallet={}
        for _,id in ipairs(F.sorted(review.cost)) do wallet[id]=GetPlayerCurrency(id) or 0 end
        label("Summary",next(wallet) and (T("balance").."   "..F.cost(wallet)) or "","white")
        label("PartTitle",next(wallet) and T("after") or "","gold")
        for _,id in ipairs(F.sorted(review.cost)) do
            local n=wallet[id]-review.cost[id]
            details{title=F.text("SYS_MONEY_TYPE_"..id,T("currency"..id)),value=F.number(n),color=n<0 and "bad" or "ok"}
        end
        if v and F.bags[v.id] then
            local b=F.bags[v.id]
            details{id=b.item,title=F.name(b.item),value=b.count.." "..T("perBag")}
        end
        U.empty=T("nothingHere")
        options(nil,nil)
        status(review.block or T("onlyShop"),review.block and "warn" or "info")
        setFooter(T("confirmBuy"),T("cancel"),not review.block)
        return
    end
    listHead(T("suppliers"),T(U.needs and "showAll" or "onlyNeeded"))
    for _,k in ipairs(F.route) do
        local map=groups[k]
        local n=#F.sorted(map)
        if not U.needs or n>0 then
            row{key=k,id=vendorIcon[k],title=F.vendorName(k),sub=T(k),value=n>0 and T("types",n) or "",color="gold"}
        end
    end
    U.empty=next(p.open) and T("bagsWaiting") or T("nothingBuy")
    local v=defaultSelection()
    if v then
        local k=v.key
        local pt,manual=F.bookmark(k)
        setHero(v.id,F.vendorName(k),F.location(k))
        local extra
        if k=="cooking" or k=="alchemy" then extra=T("also").." "..F.text("ZONE_SITNALTA_CAMP","Itnal")
        elseif k=="runes" then extra=T("runeSource")
        elseif k=="atlas" or k=="recipes" then extra=F.text("SYS_MONEY_TYPE_17",T("currency17"))
        else extra=F.text("SYS_MONEY_TYPE_0",T("currency0")).." + "..F.text("SYS_MONEY_TYPE_9",T("currency9")) end
        label("Info",T(k).."    ·    "..extra,"white")
        local hint=pt and (T("bookmark").."  "..pt.label.."  "..pt.coords) or T("bookmarkHint")
        label("Summary",k~="runes" and hint or T("manualRune"),"info",11)
        label("PartTitle",T("purchaseList"),"gold")
        needList(groups[k])
        if not next(groups[k]) then
            local pool={}
            for id in pairs(F.materials) do
                if F.source(id)==k and (F.bags[id] or not F.refine[id]) then pool[id]=true end
            end
            if k=="recipes" then
                for _,r in ipairs(F.foods) do if r.atlas then pool[r.id]=true end end
            end
            label("PartTitle",T("available"),"gold")
            for _,id in ipairs(F.sorted(pool)) do
                details{id=id,value=k=="recipes" and T(F.learned(F.items[id]) and "learned" or "unlearned") or T("inBag",U.stock[id] or 0)}
            end
        end
        options(T("map"),T(manual and "unlink" or "link"),k~="runes",k~="runes")
    else
        setHero(1244037,T("shopping"),T("total",p.reached,p.selected))
        label("Hint",T("openThenCraft"),"soft",13)
        if not next(p.open) then label("Hint",T("bookmarkHint"),"soft",13) end
        options(nil,nil)
    end
    local open=F.shopOpen()
    status(open and T("onlyShop") or T("openShop"),"soft")
    setFooter(T("reviewBuy"),T("craft"),open and next(p.buy)~=nil)
end
local function storage(p)
    local mode=U.storage
    local s=F.storage(mode,not F.job)
    local prev=F.db.recent[mode]
    local stored=s and s.stock or prev and prev.stock or {}
    local review=F.review
    local move=review and review.kind=="move"
    local bag=U.stock
    listHead(T(mode),T(mode=="bank" and "chest" or "bank"))
    local map={}
    for id in pairs(F.materials) do
        if move and review.left[id] then map[id]=true
        elseif not move and (bag[id] or stored[id]) then map[id]=true end
    end
    for _,id in ipairs(F.sorted(map)) do
        row{key=id,id=id,sub=T("inBag",bag[id] or 0),value=move and ("× "..review.left[id]) or (T(mode).."  "..(stored[id] or 0)),
            color=s and "gold" or "muted"}
    end
    U.empty=s and T("nothingMove") or T("openStorage")
    local v=defaultSelection()
    setHero(v and v.id or 1244041,move and T(review.mode) or T("storage"),s and s.label or T(mode))
    if move then
        label("Info",T("whole"),"info")
        label("Summary",T("types",#F.sorted(review.left)).."   ·   "..T("onlyMats"),"gold")
        label("PartTitle",T("moveList"),"gold")
        needList(review.left)
        options(nil,nil)
        status(T("freeBag",U.free),"white")
        setFooter(T("confirm"),T("cancel"),s and s.key==review.s.key)
        return
    end
    label("Info",s and T("freeSlots",s.empty) or prev and (T("lastSeen").."  "..prev.time) or (v and T("openStorage") or T("freeBag",U.free)),s and "ok" or (v or prev) and "warn" or "info")
    label("Summary",T("onlyMats"),"soft")
    if v then
        setHero(v.id,F.name(v.id),T("inBag",bag[v.id] or 0).."    ·    "..T(mode).." "..(stored[v.id] or 0))
        label("PartTitle",T("usedBy"),"gold")
        local material=F.bags[v.id] and F.bags[v.id].item or v.id
        for _,r in ipairs(F.foods) do
            local found=false
            for _,part in ipairs(r.parts) do
                local current=part.id
                while current do
                    if current==material then found=true break end
                    current=F.refine[current] and F.refine[current].input
                end
                if found then break end
            end
            if found then
                local qty=bag[r.id] or 0
                details{id=r.id,food=true,value=amount(qty,F.target(r)),color=selected(r.id) and "gold" or "muted"}
            end
        end
    else label("Hint",T("storageHelp"),"soft") end
    local canGet=s and next(stored)~=nil
    local canPut=false
    for id in pairs(bag) do if F.materials[id] then canPut=true break end end
    options(T("needed"),T("refresh"),canGet==true and next(p.short)~=nil)
    status(T("whole"),"soft")
    setFooter(T("get"),T("put"),canGet==true,s~=nil and canPut)
end
local function prefs()
    local db=F.db
    listHead(T("profiles"),nil)
    U.item=db.current
    for i,profile in ipairs(db.profiles) do
        local n,first=0,nil
        for _,r in ipairs(F.foods) do if profile.enabled[r.id] and F.target(r,profile)>0 then
            n=n+1
            first=first or r.id
        end end
        row{key=i,id=first or 200277,title=F.profileName(i),sub=T("types",n).."   ·   "..T("standard").." "..profile.globalTarget,
            value=i==db.current and T("active") or "",color="ok",index=i}
    end
    local pair=F.pair()
    label("PrefName",F.profileName(db.current),"gold",15)
    label("PrefDesc",T("profileDesc"),"soft")
    label("DefaultLabel",T("globalTarget"),"gold")
    updateInput("Global",F.profile.globalTarget)
    button("SaveGlobal",T("save"))
    AFFAuto:SetChecked(pair and db.pairs[pair]==db.current or false)
    AFFMini:SetChecked(not db.hideMini)
    label("AutoLabel",T("autoPair").."  "..(pair or ""),"white")
    label("MiniLabel",T("mini"),"white")
    label("CloneLabel",T("copy"),"gold",13)
    label("CloneHint",T("copyHint"),"soft")
    button("Create",T("create"))
    button("Remove",T(U.deleting and "confirmDelete" or "remove"),db.current>#F.presetKeys)
    button("Home",T("resetPos"))
    status(T("settingsHint"),"info")
    setFooter(T("overview"),nil)
end

local views={overview,craft,shopping,storage,prefs}
local function render()
    if not AFFWindow:IsVisible() or not F.db then return end
    F.dirty=false
    U.rows,U.parts,U.selected,U.empty={},{},nil,nil
    U.stock,U.free=F.scan()
    local t=U.tab
    if F.review and not F.job and not F.same(F.review.stock,U.stock) then
        local kind=F.review.kind
        F.review=nil
        F.notice=nil
        if kind~="craft" then F.notify(T("changed"),"warn") end
    end
    if t==2 and not F.job and not F.review then
        local notice,tone=F.notice,F.tone
        F.prepareCraft()
        if notice then F.notice,F.tone=notice,tone end
        F.dirty=false
    end
    if F.review and F.review.kind=="move" then
        local frame,key=F.storageFrame(U.storage)
        if frame~=F.review.s.frame or key~=F.review.s.key then
            F.review=nil
            F.notify(T("closed"),"warn")
        end
    end
    local p=F.review and F.review.kind=="craft" and F.review or F.plan(U.stock,F.profile)
    U.plan=p
    label("Title","Arcadia Food Factory    ·    "..F.version.."    ·    /aff","white",14)
    show("Version",false)
    for i,k in ipairs(tabs) do
        local b=g("Tab"..i)
        button("Tab"..i,T(k))
        if i==t then b:LockHighlight() else b:UnlockHighlight() end
        show("Under"..i,i==t)
    end
    button("Profile",F.profileName(F.db.current))
    show("Search",t==1)
    show("Prefs",t==5)
    show("Detail",t~=5)
    for _,k in ipairs({"Target","TargetLabel","Apply","Reset","Favorite"}) do show(k,false) end
    for _,k in ipairs({"Info","Summary","PartTitle","PartCount","Hint"}) do label(k,"") end
    views[t](p)
    paintRows()
    paintParts()
    bar("TotalFill","TotalTrack",p.filled,p.goal,484)
    show("Launcher",not F.db.hideMini)
end
F.render=render
local function reset()
    F.review=nil
    F.notice=nil
    U.edited=nil
    U.deleting=nil
    U.offset,U.skip=0,0
    U.item=nil
    for _,k in ipairs({"Target","Custom","Search","Global"}) do g(k):ClearFocus() end
    AFFMenu:Hide()
end
function F.go(tab,preferred)
    if F.job then return end
    reset()
    U.tab=tab
    U.item=preferred
    if tab==2 then U.mode="order" F.prepareCraft() end
    if tab==3 then U.needs=not preferred F.points=F.bookmarks() end
    if tab==4 then
        if F.storageFrame("chest") then U.storage="chest"
        elseif F.storageFrame("bank") then U.storage="bank" end
    end
    if tab==5 then U.skip=math.floor((F.db.current-1)/8)*8 end
    render()
end
local function targetInput(k)
    if F.job then return end
    local n=F.validTarget(g(k):GetText())
    if not n then F.notify(T("invalid"),"warn") return end
    if k=="Target" and U.selected then
        F.profile.overrides[U.item]=n
        F.profile.enabled[U.item]=n>0
    elseif k=="Global" then F.profile.globalTarget=n
    else return end
    U.edited=nil
    g(k):ClearFocus()
    F.changed()
    F.notify(T("saved"),"ok")
end
function F.search()
    if U.internal or U.tab~=1 or not F.db or not AFFWindow or not AFFWindow:IsVisible() then return end
    U.item,U.skip,U.offset,U.edited=nil,0,0,nil
    F.dirty=true
end
function F.input(k)
    if not U.internal then U.edited=k end
end
function F.cancelEdit(k)
    U.edited=nil
    if k=="Search" or k=="Custom" then g(k):SetText("") end
    F.dirty=true
end
function F.enter(k)
    if k=="Custom" then F.click("Create")
    elseif k~="Search" then targetInput(k) end
end
local function jump(id)
    U.filter=1
    AFFSearch:SetText("")
    F.go(1,id)
    for i,r in ipairs(U.rows) do
        if r.key==id then U.skip=math.floor((i-1)/8)*8 break end
    end
    render()
end
function F.selectRow(i,key)
    if F.job then return end
    if AFFMenu:IsVisible() then AFFMenu:Hide() return end
    local row=U.rows[U.skip+i]
    if not row then return end
    if U.tab==5 then
        F.choose(row.key)
        U.deleting=nil
    elseif U.tab==1 and key=="RBUTTON" then
        F.db.stars[row.id]=not F.db.stars[row.id]
    end
    U.item=row.key
    U.offset=0
    U.edited=nil
    AFFTarget:ClearFocus()
    if U.tab~=2 and not F.review then F.notice=nil end
    render()
end
function F.part(i)
    if F.job or (F.review and F.review.kind~="craft") then return end
    local v=U.parts[U.offset+i]
    if not v then return end
    if v.food or (U.tab==3 and F.items[v.id]) then jump(v.id)
    elseif v.source and U.tab~=3 then F.go(3,v.source) end
end
function F.wheel(delta,section)
    if not delta or delta==0 or AFFMenu:IsVisible() then return end
    local shift=delta<0 and 1 or -1
    if section=="part" then
        U.offset=U.offset+shift
        paintParts()
    else
        local nextPage=U.skip+shift*8
        if nextPage>=0 and nextPage<#U.rows then
            U.skip=nextPage
            if U.tab~=5 then U.item=nil end
            U.offset=0
            U.edited=nil
            render()
        end
    end
end
local function actions(key)
    local v=U.selected
    if key=="Filter" then
        if U.tab==1 then
            for i,k in ipairs(filters) do button("Pick"..i,T(k)) end
            AFFMenu:Show()
        elseif U.tab==2 then
            U.mode=U.mode=="queue" and "order" or "queue"
        elseif U.tab==3 then
            if F.review then F.review=nil else U.needs=not U.needs end
        elseif U.tab==4 then
            U.storage=U.storage=="bank" and "chest" or "bank"
            F.review=nil
        end
        U.item=nil U.skip=0 U.offset=0 F.notice=nil
        return
    end
    if key=="Primary" then
        if U.tab==1 then F.go(2)
        elseif U.tab==2 then
            if U.plan.batches==0 then F.go(1)
            elseif next(U.plan.open) or next(U.plan.buy) then
                U.mode="order" U.skip=0 U.item=nil
                F.notify(F.bagHint(U.plan) or T("missing"),"warn")
            else F.beginCraft() end
        elseif U.tab==3 then
            if F.review then F.beginBuy() else F.prepareBuy() end
            U.item=nil U.skip=0 U.offset=0
        elseif U.tab==4 then
            if F.review then F.beginMove() else F.prepareMove(U.storage,"get") end
            U.item=nil U.skip=0 U.offset=0
        else F.go(1) end
        return
    end
    if key=="Secondary" then
        if U.tab==1 then F.go(3)
        elseif U.tab==2 then F.go(U.plan.batches==0 and 4 or 2)
        elseif U.tab==3 and not F.review then F.go(2)
        elseif U.tab==5 then return
        elseif F.review then F.review=nil U.offset=0 U.item=nil U.skip=0 F.notice=nil
        else F.prepareMove(U.storage,"put") U.skip=0 U.offset=0 end
        return
    end
    if key=="Option1" or key=="Option2" then
        local first=key=="Option1"
        if U.tab==4 then
            if first then F.prepareMove(U.storage,"needed") U.skip=0 U.offset=0 else F.notice=nil end
        elseif v then
            if U.tab==3 then
                if first then F.map(v.key) else F.assign(v.key) end
            elseif v.r then
                if not first then F.go(3,v.r.atlas and "atlas" or F.source(v.r.parts[2].id))
                elseif not F.learned(v.r) and v.r.atlas then F.go(3,"recipes")
                elseif not F.learned(v.r) and (v.r.id==200149 or v.r.id==200150) then F.notify(T("itemShop"),"info")
                elseif CraftFrameOpenByRecipe then CraftFrameOpenByRecipe(v.r.recipe) end
            else F.go(first and 3 or 4,first and F.source(v.id) or nil) end
        end
    end
end
local function removeProfile()
    local db=F.db
    local i=db.current
    if i<=#F.presetKeys then return end
    if not U.deleting then U.deleting=true return end
    table.remove(db.profiles,i)
    for pair,id in pairs(db.pairs) do
        if id==i then db.pairs[pair]=nil elseif id>i then db.pairs[pair]=id-1 end
    end
    U.deleting=nil
    db.current=1
    F.profile=db.profiles[1]
    F.changed()
end
function F.click(k)
    if k=="Stop" then F.stop() render() return end
    if F.job then return end
    local tab=tonumber(k:match("^Tab(%d+)$"))
    if tab then F.go(tab) return end
    if k=="Profile" then F.go(U.tab==5 and 1 or 5) return end
    local pick=tonumber(k:match("^Pick(%d+)$"))
    local tick=tonumber(k:match("^Tick(%d+)$"))
    if AFFMenu:IsVisible() then
        AFFMenu:Hide()
        if not pick then render() return end
    end
    if k~="Remove" then U.deleting=nil end
    if pick then
        if filters[pick]=="clear" then pick=1 AFFSearch:SetText("") end
        U.filter=pick U.item=nil U.edited=nil U.skip=0 U.offset=0
    elseif tick then
        local v=U.rows[U.skip+tick]
        if v and v.r and U.tab==1 then
            U.item=v.id U.edited=nil
            F.profile.enabled[v.id]=not F.profile.enabled[v.id]
            F.changed()
            if F.profile.enabled[v.id] and F.target(v.r)==0 then F.notify(T("paused"),"warn") end
        end
    elseif k=="Prev" or k=="Next" then F.wheel(k=="Next" and -1 or 1,"list") return
    elseif k=="Favorite" and U.selected then F.db.stars[U.item]=not F.db.stars[U.item]
    elseif k=="Apply" then targetInput("Target")
    elseif k=="Reset" and U.selected then
        F.profile.overrides[U.item]=nil U.edited=nil F.changed()
    elseif k=="SaveGlobal" then targetInput("Global")
    elseif k=="Auto" then
        local pair=F.pair()
        if pair then F.db.pairs[pair]=AFFAuto:IsChecked() and F.db.current or nil end
    elseif k=="Mini" then F.db.hideMini=not AFFMini:IsChecked()
    elseif k=="Create" then
        if F.createProfile(AFFCustom:GetText()) then
            AFFCustom:SetText("") F.go(5) F.notify(T("saved"),"ok")
        else F.notify(T("badName"),"warn") end
    elseif k=="Remove" then removeProfile()
    elseif k=="Home" then F.restore(true)
    else actions(k) end
    render()
end

function F.tip(owner,k)
    if not GameTooltip then return end
    local q=tonumber(k:match("^Row(%d+)$"))
    local part=tonumber(k:match("^Part(%d+)$"))
    local row=q and U.rows and U.rows[U.skip+q] or part and U.parts and U.parts[U.offset+part]
    local id=(row and row.id) or (k=="HeroTip" and U.hero)
    GameTooltip:Hide()
    GameTooltip:SetOwner(owner,q and "ANCHOR_LEFT" or "ANCHOR_RIGHT",0,0)
    if k=="Launcher" then GameTooltip:SetText("Arcadia Food Factory   /aff\n"..T("drag"))
    elseif k=="Favorite" then GameTooltip:SetText(T("favorites"))
    elseif id then GameTooltip:SetHyperLink(string.format("|Hitem:%x|h|cffffffff[%s]|r|h",id,F.name(id)))
    else return end
    GameTooltip:Show()
end

local function place(n,resetPos)
    local f=g(n)
    local p=not resetPos and F.db[n]
    if p and p.x and p.y then
        local w,h=UIParent:GetSize()
        local a,b=f:GetSize()
        f:ClearAllAnchors()
        f:SetAnchor("TOPLEFT","TOPLEFT","UIParent",math.max(0,math.min(w-a,p.x)),math.max(0,math.min(h-b,p.y)))
    elseif resetPos then
        F.db[n]=nil
        f:ClearAllAnchors()
        if n=="Window" then f:SetAnchor("CENTER","CENTER","UIParent",0,0)
        else f:SetAnchor("TOPLEFT","TOPLEFT","MinimapFrame",-33,107) end
    end
end
function F.drag(n,start)
    if start then
        U.startX,U.startY=GetCursorPos()
        U.drag=n U.moved=false
        g(n):StartMoving("TOPLEFT")
    elseif U.drag==n then
        U.drag=nil
        g(n):StopMovingOrSizing()
        local x,y=GetCursorPos()
        U.moved=math.abs(x-U.startX)+math.abs(y-U.startY)>=4
        if not U.moved and n=="Launcher" then F.toggle() return end
        if U.moved then
            local a,b=g(n):GetPos()
            local scale=GetUIScale()
            F.db[n]={x=a/scale,y=b/scale}
            place(n)
        end
    end
end
function F.restore(resetPos)
    if not F.init() then return end
    place("Window",resetPos)
    place("Launcher",resetPos)
    icon("Mini",1244049)
    show("Launcher",not F.db.hideMini)
end
function F.shown()
    if not F.init() then return end
    local id
    for _,r in ipairs(F.foods) do if selected(r.id) then id=r.id break end end
    U.filter=1
    AFFSearch:SetText("")
    F.go(1,id)
    if id then
        for i,v in ipairs(U.rows) do if id==v.id then U.skip=8*math.floor((i-1)/8) break end end
        paintRows()
    end
end
function F.hidden()
    F.stop()
    F.review=nil
    AFFMenu:Hide()
    GameTooltip:Hide()
end
function F.toggle()
    if AFFWindow:IsVisible() then AFFWindow:Hide()
    else F.restore() AFFWindow:Show() end
end
function F.register(driver)
    for _,event in ipairs({"VARIABLES_LOADED","LOADING_END","UNIT_CLASS_CHANGED","BAG_ITEM_UPDATE","PLAYER_BAG_CHANGED_CRAFT",
        "CRAFT_LEARNRECIPE","STORE_OPEN","STORE_CLOSE","UPDATE_STORE_SELL_ITEMS","BANK_OPEN","BANK_CLOSE","BANK_UPDATE",
        "HOUSES_STORAGE_SHOW","HOUSES_STORAGE_HIDE","HOUSES_STORAGE_CHANGED","HOUSES_FURNITURE_CHANGED"}) do
        driver:RegisterEvent(event)
    end
end
function F.event(e,unit)
    if e=="UNIT_CLASS_CHANGED" then
        if unit=="player" and F.db then
            F.stop()
            F.init()
            F.changed()
            F.book=nil
            U.edited=nil
        end
        return
    end
    if e=="LOADING_END" or e=="VARIABLES_LOADED" then
        if F.job then F.stop() end
        F.book=nil
        F.review=nil
        F.restore()
        F.dirty=true
        return
    end
    if e=="STORE_OPEN" or e=="STORE_CLOSE" then F.storeEvent() end
    if e=="CRAFT_LEARNRECIPE" then F.book=nil F.review=nil end
    if not AFFWindow:IsVisible() then return end
    if U.tab==4 and not F.job and not F.review then
        if e=="BANK_OPEN" then U.storage="bank" end
        if e=="HOUSES_STORAGE_SHOW" then U.storage="chest" end
    end
    if e=="BAG_ITEM_UPDATE" or e=="PLAYER_BAG_CHANGED_CRAFT" or e=="BANK_UPDATE" or e=="HOUSES_STORAGE_CHANGED" then
        U.inventoryChanged=true
    end
    F.dirty=true
end
local function step()
    local now=GetTime()
    if F.job and now>=(U.nextPoll or 0) then
        U.nextPoll=now+.05
        F.advance()
    end
    if F.dirty and now>=(U.nextPaint or 0) then
        U.nextPaint=now+.1
        if U.inventoryChanged then
            if F.notice and not F.review and not F.job and F.tone=="warn" then F.notice=nil end
            U.inventoryChanged=nil
        end
        render()
    end
end
function F.step()
    if not F.job and (not F.dirty or not AFFWindow:IsVisible()) then return end
    local ok,reason=pcall(step)
    if not ok then
        F.dirty=false
        F.review=nil
        F.job=nil
        DEFAULT_CHAT_FRAME:AddMessage("|cffefc15eFood Factory|r  "..T("stopped").."  "..tostring(reason))
    end
end
SLASH_ARCADIAFOODFACTORY1="/aff"
SLASH_ARCADIAFOODFACTORY2="/foodfactory"
SlashCmdList["ARCADIAFOODFACTORY"]=function(_,msg)
    if tostring(msg):lower()=="stop" then F.stop() return end
    if tostring(msg):lower()=="reset" then F.restore(true) return end
    F.toggle()
end
