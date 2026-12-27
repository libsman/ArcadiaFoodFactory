-- Isolated client surface. No game connection or actual resource mutations.
now=0
bag,bank,chest,merch={}, {}, {}, {}
stack=100
actions,messages={},{}
money={[0]=999999999,[4]=10000,[9]=20000,[17]=100000}
pair="Warden"
flag={}
function GetLanguage() return locale or "DE" end
function UnitName() return "B" end
function UnitClass() return pair,"Scout" end
function SaveVariablesPerCharacter(s) assert(s=="ArcadiaFoodFactoryDB") end
function GetTime() return now end
function GetServerDate() return "27-12-2026" end
function GetServerTime() return "12:02:44" end
function GetObjectInfo(id,field)
    if field=="imageid" then return id end
    if field=="maxheap" then return stack end
    return "I"..id
end
function TEXT(s) return s end
function GetUIScale() return 1 end
function GetCursorPos() return 22,27 end
function GetPlayerCurrency(id) return money[id] end
function GetBagPageLetTime(page) return flag.lockPage==page,-1 end
function IsSlotOpen(i) return i~=flag.closedSlot end
function item(id,n,flags) return {id=id,n=n,flags=flags or "0"} end
local function link(v)
    if v then return string.format("|Hitem:%x %s 1 1 1 1 1 1 1 1 1 1 1 1|h[%d]|h",v.id,v.flags,v.id) end
end
function GetBagItemInfo(i)
    if i>(flag.bags or 40) then return end
    local v=bag[i]
    if v then return i,1,"item",v.n,v.lock,nil,v.id end
    return i,nil,"",0,false
end
function GetBagItemLink(i) return link(bag[i]) end
local function info(v)
    if v then return 1,"item",v.n,v.lock,v.id end
    return nil,"",0,false
end
function GetBankNumItems() return flag.banks or 60 end
function GetBankItemInfo(i) return info(bank[i]) end
function GetBankItemLink(i) return link(bank[i]) end
function Houses_GetItemInfo(k,i)
    if i==-1 then return flag.chests or 40,"House" end
    return info(chest[i])
end
function Houses_GetItemLink(k,i) return link(chest[i]) end
function Houses_GetFocusFurnishingID() return flag.focus end
function CursorHasItem() return cursor~=nil end
function pickup(t,i)
    table.insert(actions,"pick")
    if not cursor then cursor=t[i] t[i]=nil
    elseif not t[i] then t[i]=cursor cursor=nil
    elseif t[i].id==cursor.id and t[i].flags==cursor.flags then
        local n=math.min(stack-t[i].n,cursor.n)
        t[i].n=t[i].n+n
        cursor.n=cursor.n-n
        if cursor.n==0 then cursor=nil end
    else error("would swap") end
end
function PickupBankItem(i) assert(IsSlotOpen(i)) pickup(bank,i) end
function PickupBagItem(i) pickup(bag,i) end
function Houses_PickupItem(k,i) pickup(chest,i) end

function OwnedRecipe(id) assert(id) return id~=flag.unknown end
function IsCraftToolNearby(g) return not flag.noTool end
function GetPlayerCurrentSkillValue(key) return flag.lvl or 120 end
function GetCraftItemList() return 1 end
function GetCraftSubType() return 1 end
function GetCraftItem(t,s,i)
    if i==-1 then return #ids end
    return 0,"Recipe",nil,ids[i],1,100,not flag.unusable,0,0,true
end
function GetCraftItemInfo(guid)
    return "food",nil,200,1,false,guid
end
function GetCraftRequestItem(g,i)
    local r=F.recipes[g]
    if i==-1 then return #r.parts,"Tool",flag.fee or 0,flag.cur or 0 end
    local p=r.parts[i]
    return p.id,"ingredient",nil,50,p.count+(flag.diff and 1 or 0)
end
function change(id,quantity)
    for i=1,(flag.bags or 40) do
        if bag[i] and bag[i].id==id then
            bag[i].n=bag[i].n+quantity
            assert(bag[i].n>=0)
            if bag[i].n==0 then bag[i]=nil end
            return
        end
    end
    assert(quantity>0)
    for i=1,(flag.bags or 40) do if not bag[i] then bag[i]=item(id,quantity) return end end
    error("no space")
end
function CreateCraftItem(id,n,k)
    actions[#actions+1]={id,n,k}
    if flag.fail then return false end
    if not flag.wait then
        local r=F.recipes[id]
        if not flag.keep then for _,part in ipairs(r.parts) do change(part.id,-part.count*n) end end
        if not flag.noOutput then change(id,r.yield*n) end
    end
end
function GetStoreSellItems()return #merch end
function GetStoreSellItemInfo(i)
    local o=merch[i]
    if o then return 1,"item",o.price or 20,o.cur or 0,o.avail or 99999,o.pack or 1,o.heap or stack,o.extra,o.other,o.id end
end
function StoreBuyItem(i,n)
    local o=merch[i]
    table.insert(actions,{o.id,n})
    if not flag.wait then
        if not flag.skipPayment then
            money[o.cur or 0]=money[o.cur or 0]-(o.price or 20)*(n/(o.pack or 1))
            if o.extra then money[o.other]=money[o.other]-o.extra*(n/(o.pack or 1)) end
        end
        if not flag.noOutput then change(o.id,n) end
    end
end
function TB_GetActiveBookmarkCount() return 1 end
function TB_GetTeleportInfo() return 1,"50 Mats",7,10,10,11,"Boulderwind (62.3 / 40.8)" end
function noop()end
local widget={GetFrameLevel=function(s)return s.level or 1 end,SetFrameLevel=function(s,n)s.level=n end,
    SetSize=function(s,w,h) s.w=w s.h=h end,GetSize=function(s)return s.w or 1460,s.h or 880 end,
    SetText=function(self,x) self.text=x end,GetText=function(self)return self.text or "" end,
    SetColor=noop,SetAlpha=noop,SetFile=noop,SetHyperLink=noop,SetOwner=noop,
    SetChecked=function(s,v)s.tick=v end,IsChecked=function(s) return s.tick end,
    Show=function(s)s.visible=true end,Hide=function(s)s.visible=false end,IsVisible=function(s) return s.visible end,
    GetID=function(s) return s.id end,SetEnable=function(s,v)s.enabled=v end,ClearFocus=noop,SetFontSize=noop,
    LockHighlight=noop,UnlockHighlight=noop,RegisterEvent=noop,ClearAllAnchors=noop,SetAnchor=noop}
function widget.make(name)
    _G[name]=setmetatable({},{__index=widget})
end
for _,k in ipairs({"BankFrame","HouseStorageFrame_1","HouseStorageFrame_2","StoreFrame","UIParent","GameTooltip"}) do widget.make(k) end
make=widget.make
HouseStorageFrame_1.DBID=7
HouseStorageFrame_2.DBID=9
StoreFrame.id=343
STOREFRAME_CURRENT_TAB="SELL"
SlashCmdList={}
DEFAULT_CHAT_FRAME={AddMessage=function(_,s) table.insert(messages,s) end}
function start()
    F=ArcadiaFoodFactory
    ids=F.sorted(F.recipes)
    F.init()
    F.restore()
end
function single(id,n)
    F.profile.enabled={[id]=true}
    F.profile.overrides={}
    F.profile.globalTarget=n
    F.changed()
end
function full(id,n)
    local r=F.recipes[id]
    for _,v in ipairs(r.parts) do change(v.id,n*v.count) end
end
function advance(n)
    for i=1,n do
        now=now+.25
        F.advance()
    end
end
function begin()
    F.prepareCraft()
    F.beginCraft()
end
function mixed(b)
    single(200173,2)
    bag[1]=item(200855,2)
    bag[2]=item(201713,8)
    bag[3]=item(202632,2)
    bag[4]=item(201951,2)
    bag[5]=item(207370,b or 1)
end
