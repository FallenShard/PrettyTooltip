# PrettyTooltip 1.5.10

## Items

- Item tooltips should no longer flicker and resize when other addons add more information, a regression from 1.5.9. Sorry everyone! ([#83](https://github.com/FallenShard/PrettyTooltip/issues/83))

# PrettyTooltip 1.5.9

## Tooltips

- Plain text tooltips that follow a unit or item tooltip now show at once, and pressing the **Default Tooltip Modifier** or leaving combat no longer brings the old unit or item back.
- A tooltip that has faded out no longer reappears, and the next tooltip no longer starts out see-through.

## Items

- Comparison panels for items in the bags no longer flicker while the mouse rests on an item. ([#81](https://github.com/FallenShard/PrettyTooltip/issues/81))
- Comparisons that can't be drawn as a panel now stay as the game's own tooltip instead of blinking.
- **Armor Texture** now also shows on armor your character can't wear.

## Units

- The **Target** row now shows a player's last name.
- Level colors now match the game's target frame. ([#80](https://github.com/FallenShard/PrettyTooltip/issues/80))

# PrettyTooltip 1.5.8

## Tooltips

- Armor and spell school textures are now lossless, and smaller.

## Items

- Active set bonuses now always show the number of pieces they need, as **(2)**. Forever only.
- Attack and casting speed on items now shows as a stat, **+1.0% Haste**.
- The mail **Armor Texture** is a bit darker and less uniform.

# PrettyTooltip 1.5.7

## Tooltips

- Added compressed versions for armor and spell school textures to reduce overall addon size.

## Units

- New option **Tooltips > Units > Unit Details > Player Titles** can be turned off to show a player's name without their title. ([#53](https://github.com/FallenShard/PrettyTooltip/issues/53))

# PrettyTooltip 1.5.6

## Tooltips

- Item tooltips on EllesmereUI's character sheet should no longer jump up when Shift shows the comparisons.

## Items

- "Equip: Reduces chance to be Dodged or Parried by 1.0%." now shows as a stat, **+1.0% Enemy Dodge/Parry Reduction**, in the attack colors.New option **Tooltips > Items > Item Details > Use Expertise Label** shows that stat as **+1.0% Expertise** instead. Off by default.
- Feral attack power ("+N Attack Power in Cat, Bear, and Dire Bear forms only."), ranged attack speed on quivers and ammo pouches, and ranged hit chance now show as stats: **Feral Attack Power**, **Ranged Attack Speed**, and **Ranged Hit Chance**. This works on English clients.
- New option **Tooltips > Items > Item Details > Mana from Spirit** shows how much mana per 5 seconds an item's Spirit restores while not casting, and, with Reverence, while casting. Off by default. Currently only supports Paladin's Reverence talent for in-combat option.

## Spells

- New option **Tooltips > Spells > Spell Details > School Texture** shows fire, frost, nature, shadow, arcane, and holy spells over a soft procedural texture in their school's color: glowing smoke, glacier ice in cold light, dappled sunlight, coiling smoke, a starry sigil, or shafts of light. It follows the school colors you set. **School Texture Opacity** sets its strength. On by default.

# PrettyTooltip 1.5.5

## Tooltips

- Tooltips that the game or another addon, such as Forever Mouse Tooltip or MouseTip, anchors to the cursor no longer lag. **Follow Cursor** now stands aside while the game moves the tooltip, and the panel moves with it. ([#70](https://github.com/FallenShard/PrettyTooltip/issues/70))
- Moving the mouse from one item to another is faster.
- On the Russian client, the "·" between words, as in "Кольчуга · Голова", no longer shows as an empty box in Friz Quadrata, whose Cyrillic font has no such dot. A "∙" is drawn in its place. ([#78](https://github.com/FallenShard/PrettyTooltip/issues/78))

## Items

- **Armor Texture** now also covers necks, rings, trinkets, relics, and off-hand items, with velvet and gold thread.
- Disenchant results are corrected. Green weapons of item level 21–30 give Greater Magic Essence, and green weapons from item level 51 give a shard 5% of the time. Epic weapons from item level 61 give one Nexus Crystal 33.3% of the time and two 66.6% of the time. Blue items below item level 11 and green weapons below 6 no longer list results. The expected value now adds up the results that have an auction price, even when another one has none. ([#79](https://github.com/FallenShard/PrettyTooltip/issues/79))

## Spells

- Spells that deal or heal damage over time now show **Damage per Cast Time** or **Healing per Cast Time** under **Rates**. This is everything one cast deals with every tick counted, divided by its cast time (for an instant spell, the global cooldown), so a damage-over-time spell compares with a direct-damage one. Channeled spells don't show it. ([#71](https://github.com/FallenShard/PrettyTooltip/issues/71))
- Life Tap and Dark Sacrifice show a **Spirit Coefficient** row, splitting the health they convert into its base and the part from your Spirit. Improved Life Tap is counted. ([#13](https://github.com/FallenShard/PrettyTooltip/issues/13))

## Units

- New option **Tooltips > Units > Unit Details > Faction Background Art** can be turned off to drop the Alliance or Horde crest from player panels. ([#68](https://github.com/FallenShard/PrettyTooltip/issues/68))

# PrettyTooltip 1.5.4

## Tooltips

- **Restyle** is now the first option on the Tooltips page and on each tooltip type's page, above **Appearance**, instead of under **Behavior**.
- New option **Tooltips > Behavior > Mouse Anchor Direction** picks the side of the cursor that tooltips following it grow toward: top left, top right, bottom left, or bottom right. A tooltip that would clip against the screen is reflowed in the opposite direction. Top right by default, as before. ([#67](https://github.com/FallenShard/PrettyTooltip/issues/67))

## Items

- New option **Tooltips > Items > Item Details > Armor Texture** shows cloth, leather, mail, or plate over the panel's background, in soft patches, for items of that armor type. On by default.

## Units

- New option **Tooltips > Units > Unit Details > Elite Background Art** can be turned off to drop the dragon from elite, rare, and boss NPC panels. ([#68](https://github.com/FallenShard/PrettyTooltip/issues/68))

## Quests

- New option **Tooltips > Quests > Quest Details > Dark Parchment** shows quest tooltips, Quest Items, and items that begin a quest on DialogueUI's dark paper with light text. It is also under **Tooltips > Items > Item Details**, and shows while **Quest Parchment** is on.

# PrettyTooltip 1.5.3

## Tooltips

- **Hide in Combat** now moves the game's tooltip off the screen in combat instead of hiding it, so it no longer runs the game's own tooltip code under PrettyTooltip's taint. A tooltip still open when combat ends comes back.

## Mounts, toys, and pets

- Mounts, toys, and companion pets now get panels. Mounts and pets show as the spell that summons them, labeled **Mount** or **Pet**; a pet in the Pet Journal shows its own icon. Toys show as their item, with **Toy** under the name. Turn this off under **Tooltips > Other Tooltips > Mounts, Toys, and Pets > Restyle**.

## Items

- New option **Tooltips > Items > Item Details > Appearance Collection** says in an item's footer whether you have collected its appearance, from this item or another. Off by default: only the game's own line for an appearance you have not collected shows.
- Set bonuses now use the same stat wording as the item's own stats, as **+18 Spell Power**; a bonus with two stats gets a row for each.
- Enchants that list healing and damage spells separately, such as "Healing Spells +11, Damage Spells +4", now show a row for each stat, worded as the item's own stats.
- Recipe tooltips for set items no longer list the set's bonuses among the reagents.
- Recipes at a trainer now show whether the item they create binds when picked up or when equipped, as recipes at a vendor already did.

## Spells

- Spells with a range for each kind of target, such as Holy Shock's "Enemy: 20 yd range" and "Friendly: 40 yd range", show both in one range cell, as **20 / 40 yd** under **Enemy / Friendly**.

## Units

- New option **Tooltips > Units > Behavior > Default Position on Unit Frames** keeps tooltips from raid, party, player, and target frames at their default position, so they do not cover the frames around them, while units in the world still follow the cursor. It shows while **Follow Cursor** is on for units; off by default.

## World objects

- A locked chest no longer says **Locked** twice; the word under its name takes the game's lockpicking color.

# PrettyTooltip 1.5.2

## Items

- New option **Tooltips > Items > Item Details > Primary Stat Colors** gives Strength, Agility, Stamina, Intellect, and Spirit each a color of their own. Until you choose one, a stat keeps the Primary color.
- Enchants that add healing and spell damage, such as "Healing and Spell Damage +8", now show as **Spell Power**, the same as the item's own stats. Enchants that separate their bonuses with slashes, such as "Healing and Spell Damage +13/Intellect +15", now show one row per stat.

## Spells

- **Tooltips > Appearance > School Colors** now has Physical and Bleed swatches. Physical class attacks, such as Ambush and Sinister Strike, and bleeds, such as Garrote, Rip, and Rupture, stay untinted until you choose a color for them. Once you do, they take that color and a school badge. A school named in the spell's description still takes priority.

# PrettyTooltip 1.5.1

## Tooltips

- New option **Tooltips > Behavior > Hide in Combat** keeps every tooltip hidden while you are in combat, and hides one already open when combat begins. Tooltips show again once combat ends. Off by default. ([#74](https://github.com/FallenShard/PrettyTooltip/issues/74))
- New options **Tooltips > Behavior > Mouse Anchor X** and **Mouse Anchor Y** move tooltips that follow the cursor by up to 100 pixels in each direction. ([#67](https://github.com/FallenShard/PrettyTooltip/issues/67))
- Much faster item tooltips with addons that read items through hidden tooltips of their own, such as Pawn: a bag item's tooltip no longer draws a panel for each of those reads. `/ptip scanners` lists the tooltips skipped. ([#63](https://github.com/FallenShard/PrettyTooltip/pull/63) by [@developer-felipe](https://github.com/developer-felipe))

## Items

- Durability is now the game's own wording with its numbers colored from red to green, instead of a bar. New option **Tooltips > Items > Item Details > Show Durability as Icon** shows an anvil in place of the word.
- New option **Tooltips > Items > Item Details > Rarity** adds the item's rarity after its type and slot under its name, as "Mail Belt · Epic". Off by default.
- New option **Tooltips > Items > Item Details > Per-Item Price** can be turned off to show only a stack's total sell price. ([#20](https://github.com/FallenShard/PrettyTooltip/issues/20), [#68](https://github.com/FallenShard/PrettyTooltip/issues/68))

## Units

- New option **Tooltips > Units > Unit Details > Guild Rank** shows a player's rank before their guild, as "Officer of Night Watch". Off by default. ([#53](https://github.com/FallenShard/PrettyTooltip/issues/53))

## World objects

- New option **Tooltips > Objects > Object Details > Name-Only Objects** can be turned off to leave signs, path markers, mailboxes, and other objects that are only a name with the game's own tooltip. Herbs, ore, chests, and quest objects still get panels.

# PrettyTooltip 1.5.0

## Style editor

- The style editor was redone to be more intuitive to use. All options are divided into "General" that concern high-level settings and "All Tooltips" that contain general settings for all tooltips as well as per-tooltip type settings that can override general settings for the given type.
- New settings: **Row Spacing** and **Section Spacing**, and per type its own scale, padding, minimum width, panel style, opacities, and icon placement. Tooltip fading, with **Fade Delay** and **Fade Duration**, is now under All Tooltips' Behavior.
- Fixed errors when choosing a font for a single part.

## Tooltips

- Fixed a Lua error that occurred if a font was found missing.

## Items

- Set bonuses you have earned stay with their set instead of falling among other addons' rows, and show the pieces they need, as **(2)**, when the pieces you wear leave no doubt. Each bonus wraps beside its count.
- Enchants come after the item's own Equip and chance on hit effects again, as before 1.4.0, without extra space around them. Another player's temporary weapon enchant, as **Windfury 4**, now shows with the enchants.
- The Hearthstone shows your home in blue. ([#19](https://github.com/FallenShard/PrettyTooltip/issues/19))

# PrettyTooltip 1.4.2

## Tooltips

- Tooltip fading is now off by default: panels for units, unit frames, and world objects hide as soon as the cursor leaves them, as they did before 1.4.1. **Enable tooltip fading** in the style editor turns it on, with the **Fade delay** and **Fade duration** below it. Fading with the game's own timing is gone; if you had turned on custom fade timings in 1.4.1, fading stays on.

## Spells

- A cast time, cost, or cooldown too long for its place in the spell strip, such as Russian's "Мгновенное действие", now shrinks to stay on one line instead of wrapping onto the caption under it. ([#58](https://github.com/FallenShard/PrettyTooltip/issues/58))

# PrettyTooltip 1.4.1

## Tooltips

- Panels for units, unit frames, and world objects now fade out with the game's own fade when the cursor leaves them, instead of vanishing at once. **Custom fade timings** in the style editor sets a **Fade delay** and **Fade duration** of your own (0 to 5 seconds each); both at zero hides them at once. Other tooltips still hide at once, as the game's do. ([#64](https://github.com/FallenShard/PrettyTooltip/pull/64) by [@adambowles](https://github.com/adambowles), [#60](https://github.com/FallenShard/PrettyTooltip/issues/60))
- Minimap: Blizzard recently removed nearly all data reading capabilities from minimap tooltips. The panel now shows the game's own text, in its font and color, inside the PrettyTooltip frame. Herb and ore skill levels and player class colors are no longer shown on the minimap, as the names cannot be read.
- Skinnable creatures, herbs, and ore now show the game's own skill-up color, including creatures missing from Classic's loot tables. ([#50](https://github.com/FallenShard/PrettyTooltip/issues/50))
- Other addons' tooltips placed beside a PrettyTooltip panel, such as ForeverDungeonJournal's item comparisons, now line up with the panel instead of overlapping it. ([#56](https://github.com/FallenShard/PrettyTooltip/issues/56))

## Spells

- Spell power now shows a row for each component of a spell: Holy Shock's damage or heal, a seal's strike, its Judgement, and Seal of Command's Judgement on a stunned target, Immolate's hit and its burn. Talents that change a coefficient are counted. Coefficients come from the live WoW Forever client (build 1.60.1.70938), including Wild Growth's doubled coefficient and Wrack's rework. Volley no longer shows a spell power estimate it does not have.
- The High Order Skyborne racial Read Leyline now shows as Arcane; Skysight, Walk on Air, and the Gnome racial Eureka! show as Nature. ([#62](https://github.com/FallenShard/PrettyTooltip/issues/62))

# PrettyTooltip 1.4.0

## Retail

- PrettyTooltip now runs on retail World of Warcraft as well as WoW Forever, from the same download: each game loads its own files. ([#54](https://github.com/FallenShard/PrettyTooltip/pull/54) by [@kayti-wow](https://github.com/kayti-wow))
- Players show their specialization and realm, when the game's tooltip gives them. ([#54](https://github.com/FallenShard/PrettyTooltip/pull/54) by [@kayti-wow](https://github.com/kayti-wow))
- Spells show their school, damage and healing per second and per mana read from their description, and the recharge and cooldown of spells with charges. ([#54](https://github.com/FallenShard/PrettyTooltip/pull/54) by [@kayti-wow](https://github.com/kayti-wow))
- Items show their loot source, upgrade level, and transmog lines, retail's secondary stats, gems, sockets, and crafted quality, and grey out primary stats your specialization does not use. The "Shift click to socket" hint is hidden. ([#54](https://github.com/FallenShard/PrettyTooltip/pull/54) by [@kayti-wow](https://github.com/kayti-wow))
- Fixed set bonuses and profession recipes showing incorrectly, and an error when opening some style editor pages. ([#54](https://github.com/FallenShard/PrettyTooltip/pull/54) by [@kayti-wow](https://github.com/kayti-wow))

## Tooltips

- Players from another realm show the realm beside their guild, in a style of its own (**Guild realm**, on by default). ([#54](https://github.com/FallenShard/PrettyTooltip/pull/54) by [@kayti-wow](https://github.com/kayti-wow))
- Minimap: the arrow for a node above or below you now sits on the right, after its skill, and names the game greys (indoors, another floor) stay grey. ([#54](https://github.com/FallenShard/PrettyTooltip/pull/54) by [@kayti-wow](https://github.com/kayti-wow))
- Item enchants now come before Equip effects, as in the game's own tooltip. ([#54](https://github.com/FallenShard/PrettyTooltip/pull/54) by [@kayti-wow](https://github.com/kayti-wow))
- The game's own tooltip, when it follows the cursor, is placed reliably even when its height is hidden from addons. ([#54](https://github.com/FallenShard/PrettyTooltip/pull/54) by [@kayti-wow](https://github.com/kayti-wow))

# PrettyTooltip 1.3.9

## Tooltips

- Buff and debuff panels no longer show the spell ID as their description when the game's `tooltipShowAuraSpellIDs` setting is on (other addons, such as Platynator, can turn it on). The ID now shows at the bottom of the panel, and the **IDs** detail option covers buffs and debuffs too. ([#49](https://github.com/FallenShard/PrettyTooltip/issues/49))
- The **Skinnable** badge on a dead creature now shows in your Skinning skill-up color, so the difficulty shows without holding the details key. ([#50](https://github.com/FallenShard/PrettyTooltip/issues/50))
- Spell power coefficients, spell schools, and weapon imbues now come from the live WoW Forever client instead of the beta, including its new and removed talents and changed spell ranks. NOTE: There are still spell coefficient issues and a new system will be in place for 1.4.0+.

# PrettyTooltip 1.3.8

## Tooltips

- Fixed a flicker on action bar items with comparisons, when their tooltip follows the cursor.

## Compatibility

- **DialogueUI**: tooltips for quest reward items no longer jump up and down while other addons add their own rows.

## Bug reports

- Reworked `/ptip perf`: it now breaks down PrettyTooltip's work by hook, timer, and stage per tooltip update, so runs can be compared across versions.
- Added `/ptip bench`, which times the hovered tooltip's refresh with PrettyTooltip off and on, and `/ptip perf ab`, which compares frame times with PrettyTooltip switched off and on. Both take a label to name the run in the report.

# PrettyTooltip 1.3.7

## Tooltips

- Added **Armor colors** under Item Details: the armor type in an item's subtitle (cloth, leather, mail, or plate) takes its own color, each with a color picker to change it. Off by default. Armor class requirement (red color) still remain unchanged. *Note: We may alter this feature in the future with a thematic tooltip backdrop texture.*
- The spell power breakdown under Spell Details is now marked experimental, as not all of its values are correct yet.
- Blank lines that other addons put between their sections now correctly show as a gap. ([#41](https://github.com/FallenShard/PrettyTooltip/pull/41) by [@kayti-wow](https://github.com/kayti-wow))

## Compatibility

- **EllesmereUI**: tooltips now respect its **Show Tooltips** setting (Out of Combat, Out of Boss Combat, Never) instead of flashing briefly when it hides them. Its peek modifier brings the panel back while held.

## Bug reports

- Tooltip traces now mark a tooltip another addon has hidden as "shown, out of sight".

# PrettyTooltip 1.3.6

## Tooltips

- Added **Mail** attachment summaries with item icons, quality-colored names, quantities, and a total item count. Auctionator's price rows appear beneath each attachment, with its total value in the footer. Mail has its own Restyle switch and style-editor preview; individual attachments keep their normal item tooltips.
- Added **Weapon imbues**: hovering a temporary weapon enchant shows the spell that applied it, its weapon slot, charges, and time remaining. Supported imbues include shaman weapon enchants, poisons, oils, and sharpening stones. ([#39](https://github.com/FallenShard/PrettyTooltip/pull/39), [#43](https://github.com/FallenShard/PrettyTooltip/pull/43) by [@kayti-wow](https://github.com/kayti-wow))
- Reworked comparison placement around the Pretty panels' own dimensions with a new, custom anchoring logic.
- Improved pixel alignment of tooltip text, borders, and other panel elements at different UI scales.

## Performance

- Reduced repeated item reads, rendering, and anchor changes during auction-house and comparison refreshes. Pretty placement no longer inflates hidden native tooltips to match the panels' dimensions.

## Bug reports

- Tooltip traces now include equipped comparison panels. Performance reports include placement and dragging measurements, and `/ptip perf <seconds>` accepts a capture duration.

# PrettyTooltip 1.3.5

## Performance

- ItemLite and Pretty item panels now use separate processing paths, avoiding duplicate work on the same tooltip.
- Added several skips and caching steps to minimize stutter on tooltip refresh, particularly in comparison mode.
- *Note: Please report any issues with the new item processing paths.*

## Tooltips

- Improved comparison panel sizing and anchoring while the game refreshes equipped items.
- Fixed flickering during tooltip anchoring and layout issues when reopening the same item.

## Style editor

- Fixed Lua errors in buff and macro previews, and improved sample styling.

# PrettyTooltip 1.3.4

## Options

- Fixed the **Global scale** slider's layout on the main options page: the percentage stays inside the settings window, and the slider uses the game's artwork without overlapping custom graphics.

# PrettyTooltip 1.3.3

## Tooltips

- Improved anchor restoration when the game rounds tooltip positions or adds a new anchor while the tooltip is temporarily off-screen.
- Class colors from other addons now take priority over the style editor's choices and update when those addons change their colors. The editor's class color swatches explain when another addon controls them. ([#40](https://github.com/FallenShard/PrettyTooltip/pull/40) by [@kayti-wow](https://github.com/kayti-wow))

# PrettyTooltip 1.3.2

## Options

- Added **Global scale** to resize all PrettyTooltip panels together, including text, icons, spacing, and bars, from 50% to 150%. Available on the main options page and under **All Tooltips** in the style editor. Individual text settings are preserved.
- Added **Swap Damage Stats** under **Item Details** in the style editor: weapon damage takes the large line, with DPS and speed beneath it. Off by default.

## Tooltips

- Improved anchor restoration between hovers, including when following the cursor, so tooltips do not retain their temporary off-screen position.
- Player and NPC tooltip panels now disappear immediately when the mouse leaves, without the lingering fade.
- Shield block value now appears alongside armor.
- Base weapon damage, DPS, armor, and block use steel-gray colors, with brighter numbers and dimmer labels.
- Scaled editor previews keep their clickable parts aligned and can scroll horizontally when enlarged.

# PrettyTooltip 1.3.1

## Layouts

- Added **Layout Style** to the options page: **PrettyTooltip** draws the panels as before, **Blizzard** keeps the game's own tooltips everywhere. In the Blizzard layout, or for a kind whose **Restyle** box is off, the game's tooltip shows the panel's details while the **Tooltip Details Modifier** is held: disenchant results, the spell power breakdown and rates, gathering contents, and IDs.
- **Lite tooltips** is now **Abbreviated Equip Effects**: item Equip effects are shortened wherever the game's item tooltip shows. If you had Lite tooltips on, items are no longer restyled, which gives the same tooltip.

## Tooltips

- Fixed the game's original tooltip showing under the panel as a world unit's tooltip fades, most noticeably in combat, and popping back up after combat when follow cursor is on.
- Fixed the panel briefly appearing at the tooltip's default anchor when moving between action buttons.
- NPC panels show the NPC's title next to its type ("Humanoid · Herbalism Supplier") and its faction above the PvP badge.
- Trainer recipes show the item they create, and their reagents in a list of their own, missing ones in red.
- "Locked" on chests keeps the game's color for how hard the lock is to pick, instead of always showing gray.
- Recipes no longer list their required skill as a reagent ("Cooking 0 / 80"), and show reagents listed without a count. Reagents no longer show icons, since the game only knows icons of items it has already loaded.

## Reliability

- The addon no longer changes the game's tooltip data or hides the game's tooltip, which reduces taint in combat.

## Bug reports

- Added `/ptip trace`: for a few seconds it records how the game's tooltips and their panels show, fade, and move, to copy into a bug report.

# PrettyTooltip 1.3.0

## Languages

- PrettyTooltip now works on German, French, Spanish (Spain and Mexico), Portuguese, Russian, Korean, and Simplified and Traditional Chinese clients, in addition to English. It relies heavily on built-in localization where possible. For custom addon text, we built separate per-language string tables and parsing logic. The translations are a first draft: please report anything that feels wrong.

## Tooltips

- Added the **Tooltip Details Modifier** option: disenchant results, the spell power breakdown and rates, gathering contents, and IDs show only while **Shift** is held, or always with **Always Show**. Shift is the default, which means the details stay hidden by default.
- Item, spell, and NPC panels can show the item, spell, or NPC ID at the bottom. You can turn it off with **IDs** under each panel's details in the style editor.
- Improved in-combat behavior of spell, item and unit tooltips.
- Fixed a few parsing bugs related to combo point finishers spells such as Rip.
- Improved tooltip cursor anchoring logic.
- Cursor anchoring now pauses in combat by default; change it with **Disable in combat** under **Follow cursor** in the options.
- Removed the darker band behind the footer and its opacity setting. I believe this option wasn't adding much value.

## Options

- The default tooltip modifier choices read **Ctrl** and **Alt**.
- `/ptip options` and the editor's **More options** now indicate when the game's settings window cannot open in combat.

## Reliability

- Hardened tooltip handling against values the game hides in combat and against restricted frames: a tooltip that cannot be read falls back to the game's own instead of raising an error, and the addon no longer hides the game's tooltip itself in combat.
- Fixed the "Error loading Locale/enUS.lua" Lua error at login on English clients.

# PrettyTooltip 1.2.1

## Tooltips

- Fixed comparison tooltips sliding under the hovered item's tooltip when they open to its left, as when comparing items from bags or action bars.

## Bug reports

- `/ptip anchors`, `/ptip perf`, `/ptip pixel`, and `/ptip dump` now open a window with their results already selected: press Ctrl+C to copy them into a bug report. The first line names the addon version, game client, and language.

# PrettyTooltip 1.2.0

## Tooltips

- Added an experimental **Quest parchment** option under **Quest Details** and **Item Details** in the style editor. With DialogueUI installed, quest tooltips, Quest Items, and items that begin a quest can use its brown parchment with dark ink. Off by default.
- Updated spell power coefficients from WoW Forever's client data, covering every rank of caster damage, healing, and absorb spells.
- Spell power breakdowns now distinguish **Spell Power Coefficient** from **Healing Power Coefficient**, with the percentage beside the base amount and spell power bonus.
- Updated spell schools from the latest client data, including correcting Turn Undead to Holy.
- Improved spacing around section dividers and separators across tooltip types.
- Fixed quest objectives for quests not in the log and quests already completed, and removed the duplicate Requirements heading.

## Editor

- Reorganized the settings column into **Selected Part**, **All Tooltips**, and the selected type's **Panel** and **Details** sections. The column scrolls within a fixed-height window; clicking a part returns to its controls. Per-type settings now live in the editor.
- The editor now uses Blizzard's settings frame artwork, controls, scrollbars, and tooltip type tabs by default. Choose **Blizzard** or **Flat** in the main addon options.
- Added eight school color swatches under **All Tooltips**, including Holyfire and Frostfire. Choices apply to spell panels, item stats and effects, and macros, and update without a reload.
- Added nine class color swatches under **Unit Details** for player names, panel accents, guild shades, player targets, and minimap players. Unset colors follow the game's class colors, including changes from other addons.
- **Reset all fonts and colors** now also restores stat-category, school, and class colors.
- Added a **Quest item** sample to the Items tab.

# PrettyTooltip 1.1.3

## Tooltips

- Elites, rares, rare elites, and world bosses now show the dragon from the game's target frame behind their tooltip's header.
- Unit tooltips show a health bar again, at the bottom of the panel: the game's own bar, which the game fills, so it works without the addon reading unit health. It can be turned off under **Unit Details** in the options.
- Bosses that WoW Forever reports as elites, such as faction leaders, are now shown as bosses, as the game's own tooltip names them.
- Quests hovered in the world map's quest log are now restyled, with the quest's level and status from your quest log. Lines other addons add, such as a guide's note, are kept below.
- Removed the progress bar under quest objectives; each objective still shows its count.
- Fixed divider lines that vanished, or were drawn twice as thick, depending on where the tooltip sat on screen.
- Fixed an error when a tooltip refreshed before it had any lines.

## Editor

- Added Rare elite and Boss samples to the Units tab.
- Unit samples show the health bar, each filled to its own health.

# PrettyTooltip 1.1.2

## Tooltips

- Added optional damage and healing per second and per mana under a spell's spell power breakdown.
- Unit tooltips now fade out smoothly, without the game's tooltip showing through behind them. ([#2](https://github.com/FallenShard/PrettyTooltip/issues/2))
- Removed the unit health bar, since WoW Forever does not let addons read unit health. ([#3](https://github.com/FallenShard/PrettyTooltip/issues/3))

# PrettyTooltip 1.1.1

## Tooltips

- Added optional drop tables for herb nodes, ore nodes and skinnable mobs.
- Added a new table for spell power coefficients. This is still WIP until we confirm scaling formulas for all spells in WoW Forever.
- Added clearer descriptions for quest-starting items.
- Revamped the color palette to be a little brighter and removed default colorization of primary stats.
- Toned down colorization for lite mode.
- Borders, dividers, and separators stay one pixel sharp at any UI scale.

## Editor

- Each stat category's color can be chosen in the style editor.
- Added global text size for accessibility.

# PrettyTooltip 1.1.0

## Tooltips

- Added styled macro tooltips, including spell and item previews selected through #showtooltip.
- Added pet ability, command, and stance tooltips, with autocast and active-state indicators.
- Added styled minimap tooltips.
- Added flight path tooltips showing the destination, zone, travel cost, and current location.
- Improved spell school detection with a dedicated database covering WoW Forever spells and Frostfire Bolt.
- Expanded spell damage and healing breakdowns and fixed talent tooltip layouts.
- Added markers for use effects, chance-on-hit effects, and enchants, plus number highlighting for use and proc effects.
- Improved bag tooltip handling and parsing of bonuses against specific creature types.
- Added font string caching for faster drawing, and addon memory reporting in /ptip perf.

## Editor

- Expanded style controls with padding, minimum width, Blizzard borders, and individual reset buttons; refined badges and item level icons.
