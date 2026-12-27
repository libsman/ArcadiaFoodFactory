from pathlib import Path
import re
import unittest
import xml.etree.ElementTree as ET

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / "ArcadiaFoodFactory"
LUA = Path(__file__).parent / "fixtures" / "food_factory.lua"
XML = ET.parse(ADDON / "View.xml")
FILES = (ADDON / "ArcadiaFoodFactory.toc").read_text().splitlines()


def runtime(code="DE", before=""):
    l = LuaRuntime(unpack_returned_tuples=True)
    l.globals().locale = code
    l.execute(LUA.read_text(encoding="utf-8"))
    for name in FILES:
        if name.endswith(".lua"):
            l.execute((ADDON / name).read_text(encoding="utf-8"))
    for f in XML.iter():
        if f.get("name"):
            l.globals().make(f.get("name"))
    l.execute(before + "\nstart()")
    return l


class FactoryTest(unittest.TestCase):
    def setUp(self):
        self.l = runtime()
        self.runlua = self.l.execute
        self.v = self.l.eval

    def test_ui_references_languages_and_no_item_or_macro_actions(self):
        src = "\n".join((ADDON / f).read_text(encoding="utf8") for f in FILES)
        self.assertNotRegex(src, r"(?i)\b(?:Use\w*Item|UseAction|\w*Macro\w*|Do_Teleport|WorldMap_AutoMove|CastSpellByName)\s*\(")
        self.assertNotIn("CoAManager", src)
        self.assertNotIn("CreateUIComponent", src)
        names = [e.get("name") for e in XML.iter() if e.get("name")]
        self.assertEqual(len(names), len(set(names)))
        for s in XML.findall(".//{*}Scripts"):
            for e in s:
                self.l.compile(e.text)
        self.assertEqual(len(self.v("F.foods")),23)
        self.assertEqual(self.v("#F.sorted(F.refine)"),22)
        self.assertEqual(self.v("#F.sorted(F.bags)"),13)
        langs = self.v("F.Locales")
        self.assertEqual(set(langs), set("EN DE ES FR TR RU PL CN TW KR JP".split()))
        for lang,t in langs.items():
            self.assertEqual(set(t),set(langs.EN))
            for k,v in t.items():
                self.assertTrue(v.strip())
                self.assertEqual(re.findall(r"%[sd]", v),re.findall(r"%[sd]", langs.EN[k]), (lang,k))

    def test_all_ui_tabs_filters_mouse_pages_no_mutation(self):
        self.runlua("""
            AFFWindow:Show() F.shown()
            for i=1,8 do
                local tick=_G["AFFTick"..i]
                assert(tick.visible and tick:GetFrameLevel()>_G["AFFRow"..i]:GetFrameLevel())
            end
            F.register(AFFDriver)
            for lang in pairs(F.Locales) do
                F.language=lang
                F.go(1)
                for i=1,14 do
                    F.click("Filter") F.click("Pick"..i)
                    F.click("Next") F.click("Prev")
                end
                for i=1,5 do F.click("Tab"..i) F.render() F.wheel(-1,"part") end
                F.go(3) F.click("Filter")
                for i=1,8 do F.selectRow(i) end
                F.go(4) F.click("Filter")
            end
            assert(#actions==0)
            F.go(1) F.click("Tick1") F.click("Favorite")
            assert(F.db.stars[F.foods[1].id])
            AFFSearch:SetText("Stimulant") F.search() F.render()
            assert(#F.ui.rows==1 and F.ui.selected.id==200173)
            AFFTarget:SetText("317") F.click("Apply")
            assert(F.target(F.items[200173])==317)
            F.click("Reset") assert(F.target(F.items[200173])==200)
            F.click("Profile") F.click("Home") F.hidden()
        """)

    def test_search_effect_abbreviations_and_localized_spelling(self):
        self.runlua("""
            AFFWindow:Show() F.shown()
            AFFSearch:SetText("P-DMG") F.search() F.render()
            assert(#F.ui.rows==1 and F.ui.selected.id==1244049)
            AFFSearch:SetText("p atk") F.search() F.render()
            assert(#F.ui.rows==1 and F.ui.selected.id==1244050)
            function TEXT(s) return s=="Sys200277_name" and "Helden-Trank" or s end
            AFFSearch:SetText("heldentrank") F.search() F.render()
            assert(F.ui.selected.id==200277)
            function TEXT(s) return s=="Sys200277_name" and "Зелье героя" or s end
            AFFSearch:SetText("зелье") F.search() F.render()
            assert(F.ui.selected.id==200277)
        """)

    def test_prior_goals_once_and_profile_isolation(self):
        l=runtime("zhTW","CoAFoodSettings={B={globalTarget=115,enabled={[200173]=true},overrides={[200149]=0,[1244060]=600}}}")
        l.execute("""
        assert(F.language=="TW" and F.profile.globalTarget==115)
        assert(F.profile.enabled[200173] and F.target(F.items[200149])==0 and F.target(F.items[1244060])==600)
        F.profile.overrides[1244060]=700
        CoAFoodSettings.B.overrides[1244060]=1
        F.init() assert(F.target(F.items[1244060])==700)
        assert(F.createProfile("Own") and not F.createProfile("Own"))
        F.profile.overrides[1244060]=800 F.choose(1)
        assert(F.target(F.items[1244060])==700)
        assert(not F.validTarget(-1) and not F.validTarget("3.2") and F.validTarget("0")==0)
        F.db.pairs["Mage / Scout"]=3 pair="Mage" F.init()
        assert(F.db.current==3)
        """)

    def test_single_catalogue_and_shared_recipe_ingredients(self):
        self.runlua("""
            for _,r in ipairs(F.foods) do
                assert(F.name(r.id) and F.effect(r))
                single(r.id,r.yield) full(r.id,math.ceil(r.yield/(r.minYield or r.yield)))
                local p=F.prepareCraft()
                assert(not p.block,p.block)
                F.beginCraft() advance(2) assert(not F.job)
                assert(F.scan()[r.id]>=r.yield)
                bag={}
            end
            F.profile.enabled={[1244046]=true,[1244049]=true}
            F.profile.globalTarget=5
            bag[1]=item(1244037,20)
            local p=F.prepareCraft()
            assert(p.batches==6 and p.needs[1244037]==30 and p.buy[1244037]==10)
            assert(p.buy[1244038]==12 and p.buy[1244040]==6)
        """)

    def test_alternate_ore_recipe_never_overwrites_sand_recipe(self):
        self.runlua("""
            mixed() bag[5]=item(201789,100)
            local info,request=GetCraftItemInfo,GetCraftRequestItem
            function GetCraftItemInfo(g)
                if g==552299 then return info(201725) end
                return info(g)
            end
            function GetCraftRequestItem(g,i)
                if g==552299 then
                    if i==-1 then return 1,"Tool",0,0 end
                    return 200234,"Ore",nil,50,8
                end
                return request(g,i)
            end
            table.insert(ids,552299)
            assert(not F.prepareCraft().block)
            table.remove(ids) table.insert(ids,1,552299)
            assert(not F.prepareCraft().block)
            F.beginCraft() advance(30)
            assert(not F.job and F.scan()[200173]==2)
            for _,act in ipairs(actions) do assert(act[1]~=552299) end
            for i,id in ipairs(ids) do if id==201725 then table.remove(ids,i) break end end
            F.book=nil
            local c,reason=F.recipe(F.refine[201725])
            assert(not c and reason==F.T("recipeChanged"))
        """)

    def test_manual_bags_block_before_any_craft_then_resume_and_stop_at_actual_yield(self):
        self.runlua("""
            mixed()
            local p=F.prepareCraft()
            assert(p.open[207370]==1 and not next(p.buy))
            F.beginCraft()
            assert(#actions==0 and not F.job and F.notice:find("Bitterleaf"))
            bag[5]=item(201789,100)
            begin() advance(12)
            local a=F.scan()
            assert(not F.job and a[200173]==2 and a[201789]==88 and a[201713]==4)
            assert(#actions==3 and actions[3][1]==200173)
        """)

    def test_complete_raw_stock_wins_over_closed_bags(self):
        self.runlua("""
            mixed(20)
            bag[6]=item(200333,48)
            local p=F.prepareCraft()
            assert(not next(p.open) and not next(p.buy) and p.refining[201789]==24)
            F.beginCraft() advance(10)
            assert(not F.job and F.scan()[207370]==20 and F.scan()[200173]==2)
        """)

    def test_bag_change_updates_precheck_but_does_not_silently_run(self):
        self.runlua("""
            mixed()
            AFFWindow:Show() F.shown() F.go(2) F.click("Primary")
            assert(not F.job and #actions==0 and F.ui.selected.id==207370)
            bag[5]=item(201789,100) F.event("BAG_ITEM_UPDATE") F.step()
            assert(not F.review.block and not F.job and #actions==0)
            F.click("Primary") assert(F.job)
            F.hidden() advance(5)
            assert(#actions==1 and not F.job)
        """)

    def test_shared_herbs_and_no_multiple_rounding(self):
        self.runlua("""
            F.profile.enabled={[200277]=true,[200149]=true}
            F.profile.globalTarget=3
            local p=F.prepareCraft()
            assert(p.refining[201806]==27 and p.buy[200411]==2 and p.buy[208061]==1)
            bag[1]=item(200411,1) bag[2]=item(201796,8) bag[3]=item(201806,1)
            p=F.prepareCraft()
            assert(not p.buy[200411] and p.open[200411]==1)
        """)

    def test_bags_no_per_run_cap(self):
        self.runlua("single(200173,500) bag[1]=item(207370,60) local p=F.prepareCraft() assert(p.open[207370]==60 and not p.buy[207370])")

    def test_crafting_rejects_stale_unavailable_changed_and_bad_wallet(self):
        self.runlua("""
            single(1244049,4) full(1244049,2)
            for k,v in pairs({unknown=558003,lvl=43,noTool=true,unusable=true,diff=true,fee=600000000}) do
                flag={[k]=v} begin()
                assert(not F.job and #actions==0,k)
            end
            flag={} F.prepareCraft() flag.fee=5 F.beginCraft()
            assert(#actions==0)
            F.prepareCraft() now=181 F.beginCraft() assert(#actions==0)
            F.prepareCraft() change(1244037,-1) F.beginCraft() assert(#actions==0)
        """)

    def test_crafting_requires_input_and_output_and_no_retry(self):
        self.runlua("""
            for _,k in ipairs({"keep","noOutput","wait","fail"}) do
                bag={} actions={} flag={[k]=true}
                single(1244049,4) full(1244049,2)
                begin() advance(250)
                assert(#actions==1 and not F.job,k)
            end
        """)

    def test_transient_release_stop(self):
        self.runlua("""
            single(1244049,5) full(1244049,3)
            flag.wait=true begin() assert(F.job) F.stop() advance(16)
            assert(#actions==1 and not F.job)
        """)

    def test_shop_current_menu_only_and_changed_price(self):
        self.runlua("""
            single(200173,75)
            merch={{id=207357,price=15,extra=2,other=9},{id=207370,price=4},{id=111}}
            assert(not F.prepareBuy() and #actions==0)
            StoreFrame:Show()
            local q=F.prepareBuy()
            assert(q.cost[0]==81 and q.cost[9]==6 and #q.rows==2)
            assert(#actions==0)
            merch[1].price=17 F.beginBuy() assert(#actions==0)
            F.prepareBuy() F.beginBuy() advance(10)
            assert(F.scan()[207357]==3 and F.scan()[207370]==9 and #actions==2 and not F.job)
            assert(#F.prepareBuy().rows==0)
        """)

    def test_shop_pack_rounding_payment_and_no_repeat(self):
        self.runlua("""
            single(1244049,6)
            merch={{id=1244037,pack=10,heap=10,cur=17,price=60}}
            StoreFrame:Show()
            local p=F.prepareBuy()
            assert(p.rows[1].n==20 and p.cost[17]==120)
            F.beginBuy() advance(4) assert(#actions==2 and money[17]==99880)
            for _,k in ipairs({"noOutput","skipPayment","wait"}) do
                bag={} actions={} flag={[k]=true}
                F.prepareBuy() F.beginBuy() advance(125)
                assert(#actions==1 and not F.job)
            end
        """)

    def test_shop_guards(self):
        self.runlua("""
            single(1244049,2) StoreFrame:Show()
            local o={id=1244037,cur=17,price=15}
            merch={o,o} F.prepareBuy() F.beginBuy()
            merch={o} money[17]=0 F.prepareBuy() F.beginBuy()
            money[17]=300 F.prepareBuy() F.storeEvent() F.beginBuy()
            F.prepareBuy() F.changed() F.beginBuy()
            F.prepareBuy() change(1244037,1) F.beginBuy()
            STOREFRAME_CURRENT_TAB="BUYBACK" F.prepareBuy() F.beginBuy()
            assert(#actions==0)
        """)

    def test_automatic_transport_book_hint_no_travel(self):
        self.runlua("""
            F.points=F.bookmarks()
            assert(F.bookmark("wood").label=="50 Mats" and F.bookmark("herbs").coords=="62.3 / 40.8")
            assert(not F.bookmark("recipes"))
            assert(#actions==0)
        """)

    def test_bookmark_shown_from_first_shopping_click_and_unlink_with_open_book(self):
        self.runlua("""
            single(200173,2) AFFWindow:Show() F.shown()
            F.click("Secondary")
            assert(F.ui.tab==3 and F.ui.selected.key=="ore")
            assert(AFFSummary:GetText():find("50 Mats",1,true))
            assert(AFFSummary:GetText():find("62.3 / 40.8",1,true))
            make("TeleportBook") TeleportBook.select=1 TeleportBook:Show()
            F.click("Option2")
            assert(F.db.books[115410] and AFFOption2:GetText()==F.T("unlink"))
            F.click("Option2")
            assert(not F.db.books[115410] and AFFOption2:GetText()==F.T("link"))
            assert(AFFSummary:GetText():find("50 Mats",1,true) and #actions==0)
        """)

    def test_shop_zero_balance_is_not_free(self):
        self.runlua("""
            single(1244049,4) merch={{id=1244037,pack=5,cur=17,price=10,extra=3,other=0}}
            money[17]=0 StoreFrame:Show()
            AFFWindow:Show() F.shown() F.go(3) F.click("Primary")
            assert(F.review.block==F.T("insufficient") and not AFFPrimary.enabled)
            assert(AFFSummary:GetText():find("0 "..F.T("currency17"),1,true))
            assert(not AFFSummary:GetText():find(F.T("free"),1,true))
            assert(not F.job and #actions==0)
        """)

    def test_missing_recipe_does_not_quote_free_or_partial_total(self):
        self.runlua("""
            single(1244049,2) full(1244049,1) flag.unknown=558003
            AFFWindow:Show() F.shown() F.go(2)
            assert(F.review.block and not AFFInfo:GetText():find(F.T("free"),1,true))
            F.click("Primary") assert(not F.job and #actions==0)
        """)

    def test_nearest_transport_book_point_and_explicit_choice(self):
        self.runlua("""
            function TB_GetActiveBookmarkCount() return 4 end
            function TB_GetTeleportInfo(i)
                if i==1 then return 1,"50 Mats",7,1,1,1,"Coast (69.8, 41.0)" end
                if i==2 then return 1,"Mats 1-50",7,2,2,2,"Coast (62.8, 40.7)" end
                if i==3 then return 1,"Other",8,3,3,3,"Other (62.3, 40.8)" end
                return 1,"Wood",7,4,4,4,"Coast (62.9, 40.7)"
            end
            AFFWindow:Show() F.shown() F.go(3,"ore")
            assert(AFFSummary:GetText():find("Mats 1-50",1,true))
            F.db.books[115410]=F.points[1].key
            F.go(3,"wood") assert(F.bookmark("wood").label=="50 Mats")
            assert(#actions==0)
        """)

    def test_move_chest_and_bank_material_whitelist(self):
        self.runlua("""
            HouseStorageFrame_1:Show() BankFrame:Show()
            for _,kind in ipairs({"chest","bank"}) do
                actions={} bag={item(201951,50),item(207370,2),item(200173,12),item(998,1)}
                local p=F.prepareMove(kind,"put")
                assert(#actions==0 and p.left[207370]==2 and not p.left[200173])
                F.beginMove() advance(8)
                assert(not F.job and not cursor and bag[3].id==200173 and bag[4].id==998)
                assert(not F.scan()[201951] and not F.scan()[207370])
                F.prepareMove(kind,"get") F.beginMove() advance(8)
                assert(F.scan()[201951]==50 and F.scan()[207370]==2)
            end
        """)

    def test_move_variant_isolation_stack_limit_and_disabled_slot(self):
        self.runlua("""
            BankFrame:Show() flag.closedSlot=1
            bag={item(201951,80,"1000")}
            bank={[2]=item(201951,20),[3]=item(201951,70,"1000")}
            F.prepareMove("bank","put")
            F.beginMove() advance(8)
            assert(not bank[1] and bank[2].n==20 and bank[3].n==100 and bank[4].n==50)
            assert(not F.job and not cursor and not bag[1])
        """)

    def test_move_needed_whole_stack_and_stale_storage(self):
        self.runlua("""
            single(1244049,2) BankFrame:Show()
            bank={item(1244037,17),item(1244037,50),item(201951,10)}
            local p=F.prepareMove("bank","needed")
            assert(p.left[1244037]==17 and not p.left[201951])
            F.beginMove() advance(4)
            assert(not F.job and F.scan()[1244037]==17 and bank[2].n==50)
            actions={} F.prepareMove("bank","get")
            bank[2].n=55 F.beginMove()
            assert(#actions==0 and not F.job)
            BankFrame:Hide() assert(not F.prepareMove("bank","get"))
        """)

    def test_no_bag_or_chest_changes_until_matching_confirmation(self):
        self.runlua("""
            bag={item(201951,2)}
            HouseStorageFrame_1:Show() HouseStorageFrame_2:Show()
            assert(not F.prepareMove("chest","put"))
            flag.focus=7 F.prepareMove("chest","put") flag.focus=9 F.beginMove()
            assert(#actions==0)
            BankFrame:Show() flag.banks=1 bank={item(999,1)}
            F.prepareMove("bank","put") F.beginMove()
            assert(not F.job and #actions==0)
        """)

    def test_previews_and_profile_settings_do_not_invoke_game_actions(self):
        self.runlua("""
            mixed() BankFrame:Show() StoreFrame:Show()
            merch={{id=201951,price=1}} bank={item(201951,10)}
            AFFWindow:Show() F.shown()
            F.go(2) F.click("Filter") F.click("Filter") F.go(3) F.click("Primary") F.click("Secondary")
            F.go(4) F.click("Secondary") F.click("Secondary") F.go(5)
            AFFGlobal:SetText("400") F.click("SaveGlobal")
            AFFCustom:SetText("Limon") F.click("Create")
            F.click("Remove") F.click("Remove")
            assert(F.db.current==1 and F.profile.globalTarget==400)
            assert(#actions==0)
        """)



    def test_need_only_does_not_pull_loose_stock_that_already_suffices(self):
        self.runlua("""
            single(200173,1) BankFrame:Show()
            bag={item(201713,4),item(202632,1),item(200855,1),item(201951,1)}
            bank={item(201725,99),item(200333,24)}
            local p=F.prepareMove("bank","needed")
            assert(p and p.left[200333]==24 and not p.left[201725])
            F.beginMove() advance(3)
            assert(not bank[2] and bank[1].n==99)
            begin() advance(10)
            assert(not F.job and F.scan()[200173]==2)
        """)

    def test_manual_bag_shortage_separates_buy_and_open(self):
        self.runlua("""
            single(200173,18) full(200173,18) change(201801,-54) change(207370,1)
            AFFWindow:Show() F.shown() F.go(2)
            assert(F.ui.rows[1].manual and not F.ui.rows[2].manual)
            assert(F.ui.rows[1].key~=F.ui.rows[2].key and F.ui.plan.buy[207370]==2)
            assert(F.ui.plan.open[207370]==1)
            F.selectRow(2) assert(F.ui.selected==F.ui.rows[2])
            F.click("Primary") assert(not F.job and #actions==0)
        """)

    def test_class_pair_switch_is_opt_in(self):
        self.runlua("""
            F.db.pairs["Mage / Scout"]=3
            pair="Mage" F.event("UNIT_CLASS_CHANGED","target") assert(F.db.current==1)
            F.event("UNIT_CLASS_CHANGED","player") assert(F.db.current==3)
            pair="Knight" F.event("UNIT_CLASS_CHANGED","player") assert(F.db.current==3)
            assert(#actions==0)
        """)

    def test_simultaneous_targets_all_recipes_real_minimums(self):
        self.runlua("""
            flag.bags=120 F.profile.globalTarget=7
            for _,r in ipairs(F.foods) do F.profile.enabled[r.id]=true end
            local plan=F.plan({},F.profile)
            for id,n in pairs(plan.needs) do change(id,n) end
            local preview=F.prepareCraft()
            assert(preview.selected==23 and not preview.block)
            F.beginCraft() advance(preview.batches*4)
            assert(not F.job and #actions<preview.batches)
            for _,r in ipairs(F.foods) do assert(F.scan()[r.id]>=7) end
        """)

    def test_confirmation_expired_or_replaced_is_rejected(self):
        self.runlua("""
            BankFrame:Show() StoreFrame:Show()
            mixed() F.prepareMove("bank","put")
            now=181 F.beginMove() assert(#actions==0)
            merch={{id=207357,price=10}}
            single(200173,200)
            F.prepareBuy() now=400 F.beginBuy()
            assert(not F.job and #actions==0)
        """)


    def test_ready_queue_and_completed_summary_avoid_duplicate_actions(self):
        self.runlua("""
            mixed() bag[5]=item(201789,100) AFFWindow:Show() F.shown() F.go(2)
            assert(F.ui.parts[2].value==F.T("autoQty",2))
            assert(F.ui.parts[3].value==F.T("autoQty",6))
            F.click("Primary") advance(30) F.render()
            assert(not F.job and F.ui.plan.batches==0 and F.ui.rows[1].color=="ok")
            local n=#actions F.click("Primary") assert(F.ui.tab==1 and #actions==n)
        """)

    def test_display_currency_and_exact_paid_quantity(self):
        self.runlua("""
            assert(F.number(1234567)=="1.234.567")
            F.language="EN" assert(F.number(-15400)=="-15,400")
            F.language="PL" assert(F.number(203400)=="203 400")
            single(1244049,4) merch={{id=1244037,pack=5,price=1000000}} StoreFrame:Show()
            AFFWindow:Show() F.shown() F.go(3) F.click("Primary")
            assert(F.review.cost[0]==2000000 and F.ui.parts[1].value=="997 999 999")
            assert(#actions==0)
            F.click("Primary") advance(10)
            assert(#actions==1 and actions[1][2]==10 and money[0]==997999999)
        """)

if __name__=="__main__":
    unittest.main()
