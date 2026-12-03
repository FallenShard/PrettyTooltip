-- A class spell's school comes from Data/Schools.lua by its name, ahead of
-- its wording; names the table lacks fall back to the wording.
return function(test)
    local ns = test.load({ "Core/Util.lua", "Core/Palette.lua", "Locale/Locale.lua", "Locale/English.lua",
        "Game/Game.lua", "Data/Schools.lua" })
    local detect = ns.Palette.detectSchool
    test.check("a heal names no school, the table does", detect({ "Heals a friendly target for 45 over 15 sec." }, "Renew"),
        "Holy")
    test.check("the table wins over the wording", detect({ "Causes 102 to 128 Fire damage." }, "Holy Fire"), "Holy")
    test.check("a name the table lacks falls back to the wording",
        detect({ "Increases the critical strike damage bonus of your Frost spells by 40%." }, "Ice Shards"), "Frost")
    local strike = { "An instant strike that causes 3 damage in addition to your normal weapon damage." }
    test.check("a physical attack is Physical", detect(strike, "Sinister Strike"), "Physical")
    test.check("and stays untinted until it has a color", ns.Palette.school("Physical"), nil)
    test.check("a bleed is Bleed", detect({ "Garrote the enemy, causing 144 damage over 18 sec." }, "Garrote", 703),
        "Bleed")
    test.check("a school its wording names wins over Physical",
        detect({ "Causes 40 Nature damage." }, "Sinister Strike"), "Nature")
    test.check("a physical spell that deals no damage stays without one", ns.spellSchool("Battle Stance"), nil)
    test.check("every rank shares its name's entry", ns.spellSchool("Frostbolt"), "Frost")
    test.check("a spell of two schools has its own", ns.spellSchool("Frostfire Bolt"), "Frostfire")
    test.check("and its own color", ns.util.hex(ns.Palette.schools.Frostfire), "2EC7B8")
    test.check("a magic racial has its school though its wording names none",
        detect({ "Read the leylines to find your way." }, "Read Leyline", 1259705), "Arcane")
    test.check("a physical racial stays without one", ns.spellSchool("Stoneform", 20594), nil)
end
