-- CommodityTicker: default watch lists (commodities only). Item IDs checked against the
-- Americas Normal Horde auction house and Wowhead/GameMaps Forever item pages (11 Nov 2026; charms 12 Nov 2026; ores and Arcane Crystal 14 Nov 2026; elemental reagents 22 Nov 2026; power crystals 25 Nov 2026; Nostro's Compendium 29 Nov 2026).
local _, ns = ...

ns.LISTS = {
  -- Level ~38 farming and Alchemy 225-250 (plus Philosopher's Stone mats).
  now = {
    { id = 4611,   name = "Blue Pearl" },
    { id = 3369,   name = "Grave Moss" },
    { id = 3819,   name = "Wintersbite" },
    { id = 4625,   name = "Firebloom" },
    { id = 3821,   name = "Goldthorn" },
    { id = 3357,   name = "Liferoot" },
    { id = 8831,   name = "Purple Lotus" },
    { id = 3818,   name = "Fadeleaf" },
    { id = 3358,   name = "Khadgar's Whisker" },
    { id = 8153,   name = "Wildvine" },
    { id = 3356,   name = "Kingsblood" },
    { id = 249399, name = "Frilled Lichen" },  -- Forever bonus material from mid-level herb nodes
    { id = 249424, name = "Rosecap" },         -- Forever bonus material
    { id = 3575,   name = "Iron Bar" },        -- Philosopher's Stone mat
    { id = 9262,   name = "Black Vitriol" },   -- Philosopher's Stone mat
    -- Warrior Whirlwind/Cyclonian charms (quests 1714 Essence of the Exile, 1712 Cyclonian).
    -- Tradeable common consumables, stack of 10, no bind, not quest items; listed on the AH.
    -- The Americas Normal Horde auction house lists them (item class Consumable; the feed includes
    -- them because they are on this watch list). Wowhead Forever item=4479 / 4480 / 4481.
    -- Not listed: Essence of the Exile (6851) is a quest item.
    { id = 4479,   name = "Burning Charm" },
    { id = 4480,   name = "Thundering Charm" },
    { id = 4481,   name = "Cresting Charm" },
    -- Mining ores, Arcane Crystal, and Arcanite Bar (14 Nov 2026). All tradeable
    -- Metal & Stone / Other crafting reagents, stack of 20, no bind, listed on the AH.
    -- Small and Rich Thorium veins both drop Thorium Ore (10620); added once.
    -- Wowhead Forever: item=2770, 2771, 2775, 2772, 2776, 3858, 7911, 10620, 12363, 12360.
    -- Dark Iron Ore (11370) confirmed on the Americas Normal Horde AH / questing.wiki / 60.tools.
    { id = 2770,   name = "Copper Ore" },
    { id = 2771,   name = "Tin Ore" },
    { id = 2775,   name = "Silver Ore" },
    { id = 2772,   name = "Iron Ore" },
    { id = 2776,   name = "Gold Ore" },
    { id = 3858,   name = "Mithril Ore" },
    { id = 7911,   name = "Truesilver Ore" },
    { id = 10620,  name = "Thorium Ore" },
    { id = 11370,  name = "Dark Iron Ore" },
    { id = 12363,  name = "Arcane Crystal" },
    { id = 12360,  name = "Arcanite Bar" },
    -- Elemental reagents (22 Nov 2026). All Trade Goods / Elemental (class 7, subclass 10),
    -- tradeable, listed on the AH. IDs verified against Blizzard's static-forever-us item API.
    -- Essence of Eternity is not a Forever item (no such name in the item data) and is omitted.
    { id = 7067,   name = "Elemental Earth" },
    { id = 7068,   name = "Elemental Fire" },
    { id = 7069,   name = "Elemental Air" },
    { id = 7070,   name = "Elemental Water" },
    { id = 7075,   name = "Core of Earth" },
    { id = 7076,   name = "Essence of Earth" },
    { id = 7077,   name = "Heart of Fire" },
    { id = 7078,   name = "Essence of Fire" },
    { id = 7079,   name = "Globe of Water" },
    { id = 7080,   name = "Essence of Water" },
    { id = 7081,   name = "Breath of Wind" },
    { id = 7082,   name = "Essence of Air" },
    { id = 12803,  name = "Living Essence" },
    { id = 12808,  name = "Essence of Undeath" },
    -- Un'Goro power crystals (25 Nov 2026). Verified against Blizzard's static-forever-us item API
    -- (item class Quest, common, stackable) and listed in bulk on the Americas Normal Horde auction
    -- house (/auctions/114/commodities). The feed includes them because they are on this watch list.
    { id = 11184,  name = "Blue Power Crystal" },
    { id = 11185,  name = "Green Power Crystal" },
    { id = 11186,  name = "Red Power Crystal" },
    { id = 11188,  name = "Yellow Power Crystal" },
  },
  -- Level ~50+ high-value watch list.
  later = {
    { id = 13468,  name = "Black Lotus" },
    { id = 249274, name = "Stranglevine" },
    { id = 13467,  name = "Icecap" },
    { id = 13466,  name = "Plaguebloom" },
    { id = 13465,  name = "Mountain Silversage" },
    { id = 8845,   name = "Ghost Mushroom" },
    { id = 13463,  name = "Dreamfoil" },
    { id = 8846,   name = "Gromsblood" },
    { id = 13464,  name = "Golden Sansam" },
    { id = 248822, name = "Death Lotus" },     -- new in Forever, not listed yet on 11 Nov
    { id = 248821, name = "Demonsage" },       -- new in Forever, not listed yet on 11 Nov
    { id = 248823, name = "Marefoil" },        -- new in Forever, not listed yet on 11 Nov
    -- Nostro's Compendium of Dragon Slaying (29 Nov 2026). Verified against Blizzard's
    -- static-forever-us item API: item 18401, Epic, item class Quest (12), Unique,
    -- requires 60, Warrior/Paladin, not stackable. Listed on the Americas Normal Horde
    -- auction house as item auctions (buyout), not on /commodities. The feed includes
    -- it because it is on this watch list, and takes the price from the item-auction
    -- snapshot. History starts at the first snapshot after it is added; earlier points
    -- are not invented.
    { id = 18401,  name = "Nostro's Compendium of Dragon Slaying" },
  },
}

-- 3.0.3: "High-level farmable items" - endgame / high-level farmable commodities only
-- (no low-level mats, vendor goods, crafted bars or quest items).
ns.HIGH_LEVEL = {
  -- High-level herbs (Classic + Forever endgame)
  { id = 13468,  name = "Black Lotus" },
  { id = 249274, name = "Stranglevine" },
  { id = 13467,  name = "Icecap" },
  { id = 13466,  name = "Plaguebloom" },
  { id = 13465,  name = "Mountain Silversage" },
  { id = 8845,   name = "Ghost Mushroom" },
  { id = 13463,  name = "Dreamfoil" },
  { id = 8846,   name = "Gromsblood" },
  { id = 13464,  name = "Golden Sansam" },
  { id = 248822, name = "Death Lotus" },
  { id = 248821, name = "Demonsage" },
  { id = 248823, name = "Marefoil" },
  -- High-tier ore and crystals
  { id = 10620,  name = "Thorium Ore" },
  { id = 11370,  name = "Dark Iron Ore" },
  { id = 12363,  name = "Arcane Crystal" },
  -- Elemental reagents and high-level farm drops
  { id = 7067,   name = "Elemental Earth" },
  { id = 7068,   name = "Elemental Fire" },
  { id = 7069,   name = "Elemental Air" },
  { id = 7070,   name = "Elemental Water" },
  { id = 7075,   name = "Core of Earth" },
  { id = 7076,   name = "Essence of Earth" },
  { id = 7077,   name = "Heart of Fire" },
  { id = 7078,   name = "Essence of Fire" },
  { id = 7079,   name = "Globe of Water" },
  { id = 7080,   name = "Essence of Water" },
  { id = 7081,   name = "Breath of Wind" },
  { id = 7082,   name = "Essence of Air" },
  { id = 12803,  name = "Living Essence" },
  { id = 12808,  name = "Essence of Undeath" },
  { id = 12811,  name = "Righteous Orb" },
  { id = 11184,  name = "Blue Power Crystal" },
  { id = 11185,  name = "Green Power Crystal" },
  { id = 11186,  name = "Red Power Crystal" },
  { id = 11188,  name = "Yellow Power Crystal" },
  -- High-tier leather and cloth
  { id = 8170,   name = "Rugged Leather" },
  { id = 15417,  name = "Devilsaur Leather" },
  { id = 14047,  name = "Runecloth" },
  { id = 14256,  name = "Felcloth" },
}

-- 3.0.4: crafted flasks (feed.craft) and flask reagents that may be missing from the feed.
-- Known by name/ID for Lookup and Terminal even before a feed snapshot lists them.
-- Read-only craft items: never added to the ticker lists.
ns.CRAFT_NAMES = {
  [13510] = "Flask of the Titans",
  [13511] = "Flask of Distilled Wisdom",
  [13512] = "Flask of Supreme Power",
  [13513] = "Flask of Chromatic Resistance",
  [13506] = "Flask of Petrification",
  [274273] = "Flask of Natural Accuracy",
  [274274] = "Flask of Natural Aggression",
  [274275] = "Flask of Natural Precision",
  [274276] = "Flask of Natural Swiftness",
  [18256] = "Imbued Vial",
}
