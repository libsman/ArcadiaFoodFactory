-- Food recipes and deterministic refinements checked against recipeobject.db.
local F = ArcadiaFoodFactory
F.foods = {
 {id=1244046,recipe=558000,yield=2,profession="Cooking",level=100,name="Atlas Special Pie",parts={{id=1244037,count=5},{id=1244038,count=2},{id=1244040,count=1}}},
 {id=1244049,recipe=558003,yield=2,profession="Cooking",level=100,name="Jungle Dinosaur Leg",parts={{id=1244037,count=5},{id=1244038,count=2},{id=1244040,count=1}}},
 {id=1244060,recipe=558012,yield=2,profession="Cooking",level=100,name="Prime Rib Slice",parts={{id=1244037,count=5},{id=1244038,count=2},{id=1244040,count=1}}},
 {id=1244064,recipe=558016,yield=2,profession="Alchemy",level=100,name="Experimental Dwarven Ale",parts={{id=1244037,count=5},{id=1244039,count=2},{id=1244041,count=1}}},
 {id=1244047,recipe=558001,yield=2,profession="Cooking",level=100,name="Surprise Cake",parts={{id=1244037,count=5},{id=1244038,count=2},{id=1244040,count=1}}},
 {id=1244048,recipe=558002,yield=2,profession="Cooking",level=100,name="Elven Bread with Cheese",parts={{id=1244037,count=5},{id=1244038,count=2},{id=1244040,count=1}}},
 {id=1244050,recipe=558004,yield=2,profession="Cooking",level=100,name="Atlantis Blue Trout Steak",parts={{id=1244037,count=5},{id=1244038,count=2},{id=1244040,count=1}}},
 {id=1244051,recipe=558005,yield=2,profession="Cooking",level=100,name="Surprise Cupcake",parts={{id=1244037,count=5},{id=1244038,count=2},{id=1244040,count=1}}},
 {id=1244052,recipe=558006,yield=2,profession="Cooking",level=100,name="Garuda Gumbo",parts={{id=1244037,count=5},{id=1244038,count=2},{id=1244040,count=1}}},
 {id=1244059,recipe=558011,yield=2,profession="Cooking",level=100,name="Spicy Kale Chips",parts={{id=1244037,count=5},{id=1244038,count=2},{id=1244040,count=1}}},
 {id=1244062,recipe=558014,yield=3,profession="Alchemy",level=100,name="Elven Agility Flask",parts={{id=1244037,count=5},{id=1244039,count=2},{id=1244041,count=1}}},
 {id=1244063,recipe=558015,yield=3,profession="Alchemy",level=100,name="Elven Mind Flask",parts={{id=1244037,count=5},{id=1244039,count=2},{id=1244041,count=1}}},
 {id=1244042,recipe=558007,yield=5,profession="Alchemy",level=100,name="Potion of Nature",parts={{id=1244037,count=5},{id=1244039,count=2},{id=1244041,count=1}}},
 {id=1244043,recipe=558008,yield=3,profession="Alchemy",level=100,name="Phoenix Potion of Life",parts={{id=1244037,count=5},{id=1244039,count=2},{id=1244041,count=1}}},
 {id=1244044,recipe=558009,yield=5,profession="Alchemy",level=100,name="Potion of Warriors",parts={{id=1244037,count=5},{id=1244039,count=2},{id=1244041,count=1}}},
 {id=1244045,recipe=558010,yield=3,profession="Alchemy",level=100,name="Phoenix Potion of Wisdom",parts={{id=1244037,count=5},{id=1244039,count=2},{id=1244041,count=1}}},
 {id=1244061,recipe=558013,yield=2,profession="Alchemy",level=100,name="Exquisite Potion of Life",parts={{id=1244037,count=5},{id=1244039,count=2},{id=1244041,count=1}}},
 {id=200173,recipe=550692,yield=2,minYield=1,profession="Alchemy",level=17,name="Strong Stimulant",parts={{id=200855,count=1},{id=201725,count=1},{id=201801,count=3},{id=202632,count=1},{id=201951,count=1}}},
 {id=200277,recipe=550728,yield=2,minYield=1,profession="Alchemy",level=47,name="Hero Potion",parts={{id=200855,count=1},{id=201730,count=1},{id=201806,count=3},{id=202635,count=1},{id=201953,count=1}}},
 {id=200159,recipe=550691,yield=3,minYield=1,profession="Alchemy",level=29,name="Spellweaver Potion",parts={{id=200855,count=1},{id=201715,count=1},{id=201791,count=3},{id=201952,count=1}}},
 {id=200172,recipe=550690,yield=2,minYield=1,profession="Alchemy",level=29,name="Invisibility Potion",parts={{id=200855,count=1},{id=201727,count=1},{id=201803,count=3},{id=202633,count=1},{id=201952,count=1}}},
 {id=200150,recipe=551228,yield=1,minYield=1,profession="Cooking",level=54,name="Serenstum",parts={{id=200852,count=1},{id=201769,count=1},{id=201807,count=3},{id=202636,count=1}}},
 {id=200149,recipe=550481,yield=2,minYield=1,profession="Cooking",level=50,name="Laor Forest Tart",parts={{id=200852,count=1},{id=201768,count=2},{id=201806,count=6},{id=202635,count=1},{id=203420,count=1},{id=203423,count=1}}},
}
F.names = {
 [1244037]="Sanctuary Flower Petals",
 [1244038]="Achilles Timber",
 [1244039]="Sacred Sand",
 [1244040]="Simple Elven Bowl",
 [1244041]="Simple Elven Flask",

 [200855]="Blend Rune",
 [201725]="Iron Nugget",
 [201801]="Bitterleaf Sap",
 [202632]="Bison Grass Bundle",
 [201951]="Beaker",
 [201730]="Moon Silver Nugget",
 [201806]="Sinners Palm Sap",
 [202635]="Straw Mushroom Bundle",
 [201953]="Philosopher's Egg",
 [201715]="Dark Crystal Sand",
 [201791]="Dusk Orchid Bundle",
 [201952]="Alchemy Bottle",
 [201727]="Dark Crystal Nugget",
 [201803]="Dusk Orchid Sap",
 [202633]="Foloin Nut Butter",
 [200852]="Activate Rune",
 [201769]="Dragonlair Wood Lumber",
 [201807]="Dragon Mallow Sap",
 [202636]="Mirror Sedge Bundle",
 [201768]="Tarslin Demon Wood Lumber",
 [203420]="Rare Animal Meat",
 [203423]="Golden Flour",
}

-- Verified deterministic material refinements and bag contents, data.fdb 2026-11-26.
F.refine = {
 [201713]={id=201713,input=200234,count=2,recipe=550003,skill="MINING",level=14,yield=1},
 [201715]={id=201715,input=200238,count=2,recipe=550005,skill="MINING",level=26,yield=1},
 [201718]={id=201718,input=200244,count=2,recipe=550008,skill="MINING",level=44,yield=1},
 [201725]={id=201725,input=201713,count=4,recipe=550013,skill="MINING",level=14,yield=1},
 [201727]={id=201727,input=201715,count=4,recipe=550015,skill="MINING",level=26,yield=1},
 [201730]={id=201730,input=201718,count=4,recipe=550018,skill="MINING",level=44,yield=1},
 [201758]={id=201758,input=200307,count=2,recipe=550058,skill="LUMBERING",level=44,yield=1},
 [201759]={id=201759,input=200310,count=2,recipe=550059,skill="LUMBERING",level=51,yield=1},
 [201768]={id=201768,input=201758,count=4,recipe=550068,skill="LUMBERING",level=44,yield=1},
 [201769]={id=201769,input=201759,count=4,recipe=550069,skill="LUMBERING",level=51,yield=1},
 [201789]={id=201789,input=200333,count=2,recipe=550103,skill="HERBLISM",level=14,yield=1},
 [201791]={id=201791,input=200343,count=2,recipe=550105,skill="HERBLISM",level=26,yield=1},
 [201796]={id=201796,input=200346,count=2,recipe=550108,skill="HERBLISM",level=44,yield=1},
 [201797]={id=201797,input=200349,count=2,recipe=550109,skill="HERBLISM",level=51,yield=1},
 [201801]={id=201801,input=201789,count=4,recipe=550113,skill="HERBLISM",level=14,yield=1},
 [201803]={id=201803,input=201791,count=4,recipe=550115,skill="HERBLISM",level=26,yield=1},
 [201806]={id=201806,input=201796,count=4,recipe=550118,skill="HERBLISM",level=44,yield=1},
 [201807]={id=201807,input=201797,count=4,recipe=550119,skill="HERBLISM",level=51,yield=1},
 [202632]={id=202632,input=202553,count=2,recipe=550222,skill="HERBLISM",level=11,yield=1},
 [202633]={id=202633,input=202554,count=2,recipe=550223,skill="HERBLISM",level=21,yield=1},
 [202635]={id=202635,input=202556,count=2,recipe=550225,skill="HERBLISM",level=41,yield=1},
 [202636]={id=202636,input=202557,count=2,recipe=550226,skill="HERBLISM",level=51,yield=1},
}
F.bags = {
 [200404]={item=201718,count=100},
 [200407]={item=201759,count=100},
 [200409]={item=201758,count=100},
 [200411]={item=201796,count=100},
 [200412]={item=201797,count=100},
 [207357]={item=201713,count=100},
 [207359]={item=201715,count=100},
 [207370]={item=201789,count=100},
 [207371]={item=201791,count=100},
 [208058]={item=202632,count=50},
 [208059]={item=202633,count=50},
 [208061]={item=202635,count=50},
 [208062]={item=202636,count=50},
}
F.names[200234]="Iron Ore"
F.names[200238]="Dark Crystal"
F.names[200244]="Moon Silver Ore"
F.names[200307]="Tarslin Demon Wood"
F.names[200310]="Dragonlair Wood"
F.names[200333]="Bitterleaf"
F.names[200343]="Dusk Orchid"
F.names[200346]="Sinners Palm"
F.names[200349]="Dragon Mallow"
F.names[200404]="Moon Silver Sand Bag"
F.names[200407]="Dragonlair Wood Timber Bag"
F.names[200409]="Tarslin Demon Wood Timber Bag"
F.names[200411]="Sinners Palm Bundle Bag"
F.names[200412]="Dragon Mallow Bundle Bag"
F.names[201713]="Iron Sand"
F.names[201715]="Dark Crystal Sand"
F.names[201718]="Moon Silver Sand"
F.names[201725]="Iron Nugget"
F.names[201727]="Dark Crystal Nugget"
F.names[201730]="Moon Silver Nugget"
F.names[201758]="Tarslin Demon Wood Timber"
F.names[201759]="Dragonlair Wood Timber"
F.names[201768]="Tarslin Demon Wood Lumber"
F.names[201769]="Dragonlair Wood Lumber"
F.names[201789]="Bitterleaf Bundle"
F.names[201791]="Dusk Orchid Bundle"
F.names[201796]="Sinners Palm Bundle"
F.names[201797]="Dragon Mallow Bundle"
F.names[201801]="Bitterleaf Sap"
F.names[201803]="Dusk Orchid Sap"
F.names[201806]="Sinners Palm Sap"
F.names[201807]="Dragon Mallow Sap"
F.names[202553]="Bison Grass"
F.names[202554]="Foloin Nut"
F.names[202556]="Straw Mushroom"
F.names[202557]="Mirror Sedge"
F.names[202632]="Bison Grass Bundle"
F.names[202633]="Foloin Nut Butter"
F.names[202635]="Straw Mushroom Bundle"
F.names[202636]="Mirror Sedge Bundle"
F.names[207357]="Iron Sand Bag"
F.names[207359]="Dark Crystal Sand Bag"
F.names[207370]="Bitterleaf Bundle Bag"
F.names[207371]="Dusk Orchid Bundle Bag"
F.names[208058]="Bison Grass Material Package"
F.names[208059]="Foloin Nut Butter Material Package"
F.names[208061]="Straw Mushroom Material Package"
F.names[208062]="Mirror Sedge Material Package"
