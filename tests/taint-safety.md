# Taint and restricted-data audit

Reviewed on 2026-10-19 for WoW Forever (interface 16001), against the addon's code and Blizzard's `classic_beta` UI source; reviewed again on 2026-12-05 against the code as of 1.5.2.

The addon contains guards and regression checks for the cases below. This is not a certification that no combination of client state, Blizzard changes, or other addons can cause taint. The offline Lua harness does not implement Blizzard's secure execution engine, protected-frame ancestry, or every behavior of secret primitives. Two paths are known to run Blizzard code under the addon's taint, both around pinned item links; see [Known taint paths](#known-taint-paths).

## What taint means here

Code an addon runs is insecure, and every value it writes carries that taint. Blizzard code that reads a tainted value runs tainted from then on. The addon calls no protected functions and tooltips are not protected frames, so the classic symptom, "Interface action failed because of an AddOn", is unlikely. The risk in Forever is secret values: Blizzard code running tainted loses the right to operate on them, so in combat, where unit, aura, and cooldown data are hidden, it can raise Lua errors in Blizzard files that the client attributes to the addon, and tainted fields stay tainted until Blizzard rewrites them securely.

`pcall` only contains Lua and API errors. It does not remove taint, grant access to secret values, or authorize a protected operation; permission and data checks must happen before the operation.

## Rules for new code

Every change follows these rules. A change that cannot follow one adds its path to [Known taint paths](#known-taint-paths) and its API to the tables below.

1. **Leave the player's decisions to the player.** Casting, targeting, using items, and clicking secure buttons happen only from the player's own hardware event. The addon calls no protected function and does not try to work around the restriction.
2. **Never write to Lua state Blizzard owns.** That means Blizzard's globals, fields on its frames and mixins, and tables it reads later, such as the tooltip processor's `tooltipData` and `TooltipComparisonManager`. Blizzard code that reads a value the addon wrote runs tainted from then on. Keep the addon's bookkeeping in its own weak tables keyed by the frame. Two writes are accepted, as for every addon: the addon's frame names in `UISpecialFrames` and its `SLASH_PRETTYTOOLTIP` globals (see [Client results](#client-results)).
3. **Hook Blizzard code; never replace it.** Do not assign to Blizzard functions, mixin methods, or `_G` entries, and call `SetScript` only on the addon's own frames. Observe Blizzard code with `hooksecurefunc`, `HookScript`, and `TooltipDataProcessor.AddTooltipPostCall`. Never use `AddTooltipPreCall`: the processor reads the data after its pre-calls, so anything a pre-call writes taints the fill. On the beta, `hooksecurefunc` on `GameTooltip.Hide` breaks `GameTooltip_Hide`, so watch hides with `HookScript("OnHide")`.
4. **Do not run Blizzard Lua from the addon's code.** Blizzard Lua the addon calls runs under the addon's taint: what it writes stays tainted, and in Forever it errors on any secret value it compares, indexes, or does arithmetic on, which in combat covers most unit, aura, and cooldown data. Most of it runs indirectly, through widget methods that fire a script: `Hide` on a shown frame (OnHide), `Show` on a hidden one (OnShow), and `Click` (OnClick). Widget methods implemented in C that fire no script, such as `SetText`, `SetPoint`, `SetPadding`, `SetAlpha`, and `SetAnchorType`, are allowed on frames that pass `util.canModify`; they still run any hooks placed on them. If Blizzard Lua must run, run it on the player's click and outside combat.
5. **Touch a frame the addon does not own only after `util.canModify` passes.** Hooks run for every tooltip, the forbidden ones included, so the check opens each hook. A bare `IsForbidden()` is not enough: it reports only frames explicitly marked forbidden, and its answer can itself be secret (`SecretReturnsForAspect = ObjectSecurity`). `canModify` also rejects protected frames, in combat and out, because a change made out of combat still taints the frame and shows up later as a blocked action; a frame anchored to a protected frame is protected too. It probes `GetWidth` for restrictions a frame inherits from its anchor, and treats a secret or failed answer as restricted. For a secure frame the addon creates itself (none today), check `InCombatLockdown()` before changes such as `Show`, `Hide`, `SetPoint`, `ClearAllPoints`, `SetAllPoints`, `SetSize`, `SetWidth`, `SetHeight`, `SetScale`, `SetParent`, or `SetAttribute`, and in combat defer them to `PLAYER_REGEN_ENABLED`.
6. **Register no restricted event.** An event marked `HasRestrictions = true` is off limits; in Forever 1.60.1 these include `COMBAT_LOG_EVENT` and `COMBAT_LOG_EVENT_UNFILTERED`. Combat state comes from `PLAYER_REGEN_DISABLED`, `PLAYER_REGEN_ENABLED`, and `InCombatLockdown()`.
7. **Never guess an API's signature or whether it returns secrets.** Read the API's entry in `Blizzard_APIDocumentationGenerated` in the client's UI source. The entry shows:
   - whether secret arguments are accepted: `SecretArguments = "AllowedWhenTainted"` accepts them from the addon, while `"AllowedWhenUntainted"` and `"NotAllowed"` do not
   - whether it returns secrets: `SecretReturns`, `ConditionalSecret`, the `SecretWhenUnit…Restricted` fields, and `SecretWhenAnchoringSecret`
   - whether an event is restricted: `HasRestrictions`

   Blizzard's Lua functions are not in the generated docs, so read their source, along with the scripts they fire. Whatever can come back secret goes through `util.isSecret` or `util.call` before the addon compares, indexes, joins, or does arithmetic on it.
8. **Test under restrictions before shipping.** Each new guard gets an offline test with the harness's secret stand-in. The stand-in cannot catch `==` comparisons, and it does not model taint or protected frames, so check those by reading the code. Before a release, run [Client verification](#client-verification) in combat and in an instance, where unit names and lines are hidden, with the usual addon set.

## Guards in place

| Area | Handling |
| --- | --- |
| Game functions | Integrations use `hooksecurefunc`, `HookScript`, and the tooltip processor callback API. They do not replace Blizzard functions or use secure-call wrappers to attempt protected actions. |
| Callback isolation | The processor runs callbacks an addon registers through `securecallfunction` after `forceinsecure()`, so a callback's own execution does not taint the processor. Values a callback writes into the tooltip data are not isolated, so the addon writes none: it registers no pre-call, and its post-calls only read the data. |
| Restricted data | `util.isSecret` checks secret values and, when available, inaccessible tables through `canaccesstable`. `util.call` rejects restricted arguments and results; individual consumers also validate nested fields. |
| Tooltip callbacks | Restricted callback data and failed key, read, or render operations leave or restore the native tooltip. Secret alpha and visibility arguments are not compared or formatted. |
| Combat | In combat the client hides a spell's "Cooldown remaining" line (text and color) and every font string of the game's tooltip, the spell's name included. The spell reader keeps its panel: a hidden line is kept as an opaque value and drawn by `ui.hiddenTextAt`, which passes it to a font string of its own without reading, measuring, or comparing it; rows other addons append are left out while unreadable. Font strings that showed a secret are never reused for readable text, and the panel's size comes from the addon's own numbers, so its geometry stays readable. The item, aura, and unit readers still restore the native tooltip when a line is hidden. Hide in Combat keeps the game's tooltip and its comparisons shown but parked off the screen, with no panel, rather than hiding them (see [Fixed](#fixed)). |
| Native frames | Cosmetic integrations reject forbidden and protected native frames, including outside combat. A frame whose width cannot be read is rejected too: it can inherit a forbidden layout from the frame it is anchored to without `IsForbidden` reporting it. A width that is only hidden is not a restriction, as combat hides a tooltip's size with its text. Permission-check errors or unknown permission results fail closed. |
| Layout | Cursor follow anchors GameTooltip once to a 1x1 tracker frame of the addon's that moves with the cursor, and again only when the panel's height changes; the tooltip is never reparented, and moving the mouse touches only the tracker. Cursor placement and saved anchor replay require readable coordinates. Native refitting checks dimensions and padding before arithmetic. Placement flags are reset after guarded operations fail. |
| Health bar | The renderer borrows the native bar without calling `UnitHealth`, `UnitHealthMax`, or reading the bar's value. Restricted bars are not adopted. If a borrowed bar becomes restricted, its return is deferred and retried after combat when accessible. Another addon can keep the native bar hidden (EllesmereUI's tooltip health strip setting); the panel then shows none. |
| Addon bookkeeping | Aura caching and native health-bar hook registration use addon-owned weak tables rather than adding bookkeeping fields to Blizzard objects. The editor's scanner metadata is on an addon-created frame. |
| Diagnostics | Dump output marks restricted fields rather than stringifying secrets. Anchor output omits unreadable geometry. Captures retain restricted-value markers and skip forbidden/protected frames. |

## Known taint paths

### Open

- **Comparisons a pinned item link leaves behind.** When the mouse leaves a pinned link's panel, `dismissOutsideComparisons` (`Integration/Placement.lua`) writes `ItemRefTooltip.updateTooltipTimer = nil`, a field the tooltip's own update reads; calls `Hide()` on its shown comparison tooltips, which runs their OnHide; and calls `TooltipComparisonManager:Clear`, which writes nils into the shared manager's `comparisonItem`, `comparisonIndex`, `compareInfo`, `anchorFrame`, and `tooltip`. All of these run under the addon's taint. `CompareItem` rewrites `tooltip` and `anchorFrame` first but reads `comparisonItem` before writing it again, so the next item comparison anywhere, the game tooltip's in combat included, can run tainted until Blizzard clears the manager itself. Out of combat, on the player's mouse movement. Since 1.3.6.
- **The panel's close button on a pinned link.** Its click calls `Click()` on the game's own close button (`Panel/Layout.lua`), which runs that button's OnClick and the link tooltip's OnHide under the addon's taint. On the player's click, out of combat in practice.

### Fixed

A world unit's tooltip that starts fading used to be hidden with `Hide()` outside combat, which ran `GameTooltip_OnHide` under the addon's taint. The game sets a fading tooltip's alpha every frame in C, past the `SetAlpha` hook (seen with `/ptip trace`), so the addon now moves it off the screen instead, in combat and out: it unclamps it, anchors it far below the screen's corner, pins the panel where it stood, and fades the panel. `SetClampedToScreen`, `ClearAllPoints`, and `SetPoint` run no Lua. The game hides the tooltip itself when its fade ends; new content anchors it afresh, and the addon gives its clamping back on `SetOwner` or hide (`unit/fade_in_combat.lua`, `unit/cursor_combat.lua`).

Hide in Combat (1.5.1 and 1.5.2) hid the game's tooltip with `Hide()` on every show in combat, running `GameTooltip_OnHide` under the addon's taint in combat. It now parks the tooltip the same way, along with its comparisons (`native.stow` in `Integration/Native.lua`, driven from `Integration/Cursor.lua`): on combat's start and again on every `SetOwner`, `SetPoint`, show, and fill of the game's tooltip, and after the comparison manager anchors its comparisons. The tooltip stays shown and draws no panel; its anchor type is set to `ANCHOR_NONE` (a C call) so a cursor anchor cannot pull it back. The game's last anchors are kept: when combat ends, a tooltip still shown returns to them and is drawn again, while one that faded out in combat stays parked until the game reuses it (`unit/hide_in_combat.lua`).

### Not a concern

- `Show()` on a GameTooltip that is shown already. On Forever GameTooltip has an OnShow, `GameTooltip_OnShow`: it can hide the tooltip for the gamepad and Edit Mode, fires `EventRegistry` `"Tooltip.OnShown"` (`NarratableTooltipMixin`), whose listeners, as tooltip narration, may read the tooltip's text, which combat hides, and ends with `GameTooltip_CalculatePadding`, which clears the padding. OnShow fires only when a hidden frame shows, so the addon calls `Show()` only on a tooltip that is shown: ItemLite, to lay out reworded lines when the original-tooltip key changes. Showing a hidden game tooltip from the addon would run all of the above tainted. Details calls no `Show()`: `SetPadding` resizes the tooltip at once, and its hooks on `Show` and `SetShown` take the details' room again after the game's OnShow has cleared it (`unit/native_details.lua`). `EmbeddedItemTooltip`'s OnShow is `GameTooltip_CalculatePadding` too.
- The editor's and options page's `GameTooltip:Hide()` on mouse-leave runs the same OnHide, as in most addons, outside the tooltips hovered in play.

### The game's settings window

`/ptip options` and the style editor's More options button open the addon's page with `Settings.OpenToCategory`, which runs the window's own code under the addon's taint. On retail clients this is a known cause of blocked actions in action bar and key binding settings; the author keeps it for convenience. The window does not open in combat (checked on the client), so `ns.openSettings` checks `InCombatLockdown()` first and tells the player instead (`unit/options_combat.lua`). The page's editor button opens the editor over the window and never closes it with `HideUIPanel`. The page's `OnRefresh` and `OnDefault` are called by the window directly, as for every addon's canvas page. The style editor is the addon's own frame and opens in combat.

## Blizzard APIs the addon uses

The second column says what can go wrong: **Secret** marks a value the client can hide (how the addon guards it is in the comment), **Taint** marks a call that runs Blizzard Lua or changes Blizzard data under the addon's taint, and **Low** marks static data with no known restriction. The `.luacheckrc` lists every game global the addon reads.

### Hooks and callbacks

| API | Taint / secret potential | Use in the addon |
| --- | --- | --- |
| `hooksecurefunc` | None: the hook runs after the original, and its taint stays in the hook | Post-hooks on the game's tooltips' `Show`, `SetShown`, `SetPoint`, `SetAnchorType`, `SetAlpha`, `SetOwner`, `FadeOut` (Hooks, Native, Cursor, Mail, Quest, Details); `GameTooltipStatusBar:SetPoint` (Unit); `TooltipComparisonManager.SetItemTooltip` and `AnchorShoppingTooltips` (Hooks, Cursor); `AuctionHouseUtil.SetAuctionHouseTooltip` (Hooks); the globals `GameTooltip_SetDefaultAnchor` (Cursor), `SetItemRef` (Quest), `TaxiNodeOnButtonEnter` (FlightPath), `ChatEdit_InsertLink` (Editor). |
| `Frame:HookScript` | None, as above | `OnHide`, `OnTooltipCleared`, `OnShow` on the game's tooltips (Hooks, ItemLite, Aura, Cursor); `OnHyperlinkEnter` and `OnHyperlinkLeave` on the chat frames (Quest). |
| `TooltipDataProcessor.AddTooltipPostCall` | None for the callback, which the processor runs through `securecallfunction`; its `tooltipData` can hold secrets | `ns.Processor`, in `Game/Game.lua`, registers the addon's only ones: one per data type, which runs the stages in a fixed order, each in its own `pcall` (ItemLite words item lines, Hooks draws the panel, Details lays out the details on the game's tooltip, Cursor follows the cursor). No `AddTooltipPreCall`: the processor reads the data after the pre-calls, so anything written there taints its fill. Receives `(tooltip, tooltipData)`. |
| `issecretvalue`, `canaccesstable` | None: the permitted checks | `util.isSecret`, which every read of game data goes through. |

### The game's tooltips (GameTooltip, ItemRefTooltip, ShoppingTooltip1 and 2)

| API | Taint / secret potential | Use in the addon |
| --- | --- | --- |
| `GetTooltipData`, `GetProcessingTooltipInfo` | **Secret**: in combat, line text and color and fields such as `hasDynamicData` | The item, spell, aura, and quest readers; `/ptip dump` and captures. Called through `util.call`; every field is checked with `isSecret` before use. |
| `IsTooltipType`, `GetItem`, `GetUnit` | **Secret** (results) | Which type a tooltip shows, and the item link and unit token for the readers. Through `util.call` or `pcall`. |
| `NumLines`, `GetLeftLine`, `GetRightLine` | None; the font strings they return can hold secrets | Change detection, other addons' rows, a spell line's drawn right side, and the rows ItemLite rewords. |
| FontString `GetText`, `GetTextColor` (the game's lines) | **Secret**: every drawn line in combat, the name included | Read through `safeText` and `isSecret`. A secret leaves the row out, or keeps it as an opaque value drawn by `ui.hiddenTextAt`. |
| FontString `SetText`, `SetWordWrap` (the game's lines) | None: C calls that run no Lua | ItemLite words item lines in its post-call, after the game drew them from its untouched data, and again when the modifier key changes. Until 1.3 a pre-call replaced the data's line tables instead, which tainted the rest of the processor's fill. |
| `GetOwner`, `GetName`, `GetParent` | The owner can be protected or forbidden | Quest-log buttons and chat links (Quest), captures. Owners pass `util.canModify` first. |
| `IsForbidden`, `IsProtected`, `GetWidth` (as a probe) | None | `util.canModify`: forbidden or protected frames are left alone, as is a frame whose width read fails; a failed check counts as restricted. |
| `IsShown` | **Secret** in principle | Throughout, mostly through `util.call`. |
| `GetAlpha`, `SetAlpha` | **Secret** (alpha). `SetAlpha` runs no Blizzard Lua, though other addons' hooks on it run | Keeps the game's tooltip at alpha 0 under the panel and restores it. A secret alpha restores the game's tooltip. |
| `GetWidth`, `GetHeight`, `GetPadding`, `SetPadding` | **Secret** (geometry). `SetPadding` runs no Lua | Sizes the hidden game tooltip to cover the panel, so comparisons and screen clamping treat the pair as one (Native). Checked before any arithmetic. Details takes bottom padding for its rows, as the game does for an embedded item, from the padding before it or none when that is hidden; it never reads the tooltip's size. |
| `GetMinimumWidth`, `SetMinimumWidth` | **Secret** in principle; runs no Lua | Details widens the tooltip to its rows, keeping a wider minimum the game set (as `GameTooltip_InsertFrame` does), and gives it back on hide or refill. |
| `CreateFrame` with a game tooltip as parent | None: the frame and its font strings are the addon's, with no scripts | Details' rows, in the room at the tooltip's bottom; the key shows and hides them without the game filling the tooltip again. |
| `GetNumPoints`, `GetPoint`, `ClearAllPoints`, `SetPoint` | **Secret** (anchors). `SetPoint` fires hooks, the addon's own included | Anchors comparisons to the panels, anchors GameTooltip to the cursor tracker when it starts following (not every frame), places the health bar. Snapshots through `util.framePoints` need every part readable. |
| `IsClampedToScreen`, `SetClampedToScreen`, `GetEffectiveScale` | **Secret** in principle (scale) | Cursor follow unclamps the game's tooltip while the panel keeps itself on screen; parking (fades and Hide in Combat) unclamps it while it is off the screen. |
| `SetAnchorType` | None: a C call that runs no Lua | Hide in Combat sets a parked tooltip's anchor type to `ANCHOR_NONE`; the game's next `SetOwner` sets its own. |
| `Show` | None on a shown tooltip; on a hidden one it runs `GameTooltip_OnShow`, so the addon never calls it then | Relayout after a wording switch (ItemLite). Details hooks it to take its room again after the game's OnShow. |
| `Hide` | **Taint**: runs the tooltip's OnHide (`GameTooltip_OnHide`) | Never on the game's tooltip in play. A pinned link's comparisons when the mouse leaves its panel (Placement; see [Open](#open)). The editor's and options page's hover help also hide GameTooltip, as most addons do. |
| `Click` (the pinned link's close button), `TooltipComparisonManager:Clear`, `ItemRefTooltip.updateTooltipTimer` | **Taint**: runs or writes Blizzard Lua state | The panel's close button on a pinned link; dismissing that link's comparisons (see [Open](#open)). |
| `SetOwner`, `SetText`, `AddLine`, `Show` (hover help) | As any addon's hover help | Explanations in the style editor and options page, outside the tooltips hovered in play. |

### The health bar

| API | Taint / secret potential | Use in the addon |
| --- | --- | --- |
| `GameTooltipStatusBar`: `IsShown`, `GetParent`, `SetParent`, `GetNumPoints`, `GetPoint`, `ClearAllPoints`, `SetPoint`, `GetHeight`, `SetHeight`, `GetStatusBarTexture` | Moving a protected bar would be blocked, so `util.canModify` is checked first; the bar's value is secret but never read | Borrows the game's bar into the unit panel and returns it as it was (Unit). |

### Units and auras

| API | Taint / secret potential | Use in the addon |
| --- | --- | --- |
| `UnitExists`, `UnitGUID`, `UnitTokenFromGUID`, `UnitName`, `UnitLevel`, `UnitEffectiveLevel`, `UnitClass`, `UnitRace`, `UnitFactionGroup`, `UnitReaction`, `UnitIsUnit`, `UnitIsPlayer`, `UnitIsTapDenied`, `UnitIsPVP`, `UnitIsDeadOrGhost`, `UnitIsAFK`, `UnitIsDND`, `UnitCreatureType`, `UnitClassification`, `GetGuildInfo` | **Secret** for some units, mostly in combat | Unit panels: name, level, class color, badges, reaction, guild (Game). All through `util.call`; a secret result reads as missing. |
| `UnitHealth`, `UnitHealthMax` | **Secret** in Forever | Not used by the panels. Recorded by `/ptip capture` in debug builds only, results guarded. |
| `C_UnitAuras.GetAuraDataByIndex`, `C_UnitAuras.GetAuraDataByAuraInstanceID` | **Secret** (fields such as stacks, duration, and expiration) | Aura panels (Game, Aura). Fields read through `readable` and `util.number`. |
| `GetQuestDifficultyColor` | **Secret** in principle | Level colors on quests, and on units whose own color is unknown. |
| `UnitCanAttack`, `C_PlayerInfo.GetContentDifficultyCreatureForPlayer`, `GetDifficultyColor` | The first two take secret arguments only untainted and document no secret results; the last is Blizzard Lua that only looks a color up | A unit's level color (Game), as the target frame picks it. All through `util.call`; a hidden answer falls back to the quest color. |

### Spells, items, quests, and other game data

| API | Taint / secret potential | Use in the addon |
| --- | --- | --- |
| `C_Spell.GetSpellName`, `C_Spell.GetSpellTexture`, `GetSpellInfo`, `GetSpellTexture` | Low: static data | Spell names and icons (Game, Samples). |
| `GetSpellBonusDamage`, `GetSpellBonusHealing` | **Secret** in principle (player stats) | The spell power rows. |
| `C_Item.GetItemInfo`, `GetItemInfoInstant`, `GetItemNameByID`, `GetItemIconByID`, `GetDetailedItemLevelInfo`, `GetItemCount`, `IsEquippedItem`, `GetItemLocation`, `GetStackCount`, `RequestLoadItemDataByID`, `DoesItemExistByID` | Low: static data and the player's bags | Item panels, disenchant names, stack prices, and the editor's lookup by ID. Through `pcall`, each result checked. |
| `C_QuestLog.GetInfo`, `GetLogIndexForQuestID`, `GetTitleForQuestID`, `GetQuestInfo`, `IsOnQuest`, `IsQuestFlaggedCompleted`, `RequestLoadQuestByID` | Low | Quest panels, quest levels, and the samples. |
| `GetMacroInfo`, `GetNumMacros`, `GetMacroSpell`, `GetMacroItem`, `GetMacroIndexByName` | Low | Macro panels and `#showtooltip`. |
| `GetPetActionInfo` | Low | Pet ability panels. |
| `C_PetJournal.GetPetInfoByPetID` | Low; not in the generated docs, so the icon is checked with `isSecret` | A companion pet's icon, by the `petID` the journal's button holds. |
| `GetProfessions`, `GetProfessionInfo`, `GetNumSkillLines`, `GetSkillLineInfo` | Low | The player's gathering and Enchanting skill. |
| `C_Texture.GetAtlasInfo` | Low; each field validated | The elite dragon art on units. |
| `C_CurrencyInfo.GetCoinTextureString`, `GetCoinTextureString` | Low | Money text in sell prices. |
| `NumTaxiNodes`, `TaxiNodeName`, `TaxiNodeCost`, `TaxiNodeGetType`, `BreakUpLargeNumbers` | Low | Recorded by `/ptip capture` in debug builds. |

### The addon's own frames and the game's UI

| API | Taint / secret potential | Use in the addon |
| --- | --- | --- |
| `CreateFrame`, `CreateColor`, `NineSliceUtil.ApplyLayoutByName`, `SetPortraitTexture` | None: addon-owned frames | Panels, the editor, the report window, and the cursor tracker GameTooltip hangs from while following. The editor's scanner is an addon-created `GameTooltip`, `PrettyTooltipScanner`. |
| `PixelUtil.GetPixelToUIUnitFactor`, `PixelUtil.GetNearestPixelSize`, `GetPhysicalScreenSize`, `GetCursorPosition` | **Secret** in principle; checked before arithmetic | Pixel snapping, cursor follow, the editor's dragging. |
| `Settings.RegisterCanvasLayoutCategory`, `Settings.RegisterAddOnCategory`, `InterfaceOptions_AddCategory` | None known | Registers the options page. |
| `Settings.OpenToCategory`, `InterfaceOptionsFrame_OpenToCategory` | **Taint** in the settings window; does not open in combat | `/ptip options` and the editor's More options, outside combat only. `HideUIPanel(SettingsPanel)` is not called. |
| `ShowUIPanel(ColorPickerFrame)` | Low: on the player's click, through the game's panel manager | Opens the color picker. |
| `UISpecialFrames` (`tinsert`) | Low: the addon's frame names in a shared Blizzard list, as most addons add | Escape closes the editor and the report window. |
| `C_Timer.After` | None | Deferred refits and restores (Hooks, Native). |
| `C_AddOns.GetAddOnInfo`, `GetAddOnMetadata`, `GetAddOnMemoryUsage`, `UpdateAddOnMemoryUsage` | None | Whether DialogueUI, EllesmereUI, Questie, and Auctionator are installed; the report's version line; `/ptip perf`. |
| `GetLocale`, `GetBuildInfo`, `GetTime`, `date`, `debugprofilestop`, `InCombatLockdown`, `IsAltKeyDown`, `IsControlKeyDown`, `IsShiftKeyDown` | None | The language, version, aura timers, profiling, combat checks, and modifier keys. |

### Constants and other addons

| API | Taint / secret potential | Use in the addon |
| --- | --- | --- |
| `Enum.TooltipDataType`, `Enum.TooltipDataLineType`, `Enum.ItemClass` | None: read-only | The tooltip and line types the readers compare against. |
| The game's strings, about 150 (`ITEM_*`, `SPELL_*`, `TOOLTIP_*`, `DAMAGE_SCHOOL*`, and `ITEM_MOD_*` and `TOOLTIP_ITEM_STAT_*` through `_G`) | None: read-only constants | Every reader matches the client's text against them, in the client's language. |
| `RAID_CLASS_COLORS`, `LOCALIZED_CLASS_NAMES_MALE`, `STANDARD_TEXT_FONT`, `GameTooltipText`, `GameTooltipHeaderText`, `GameFontHighlightSmall`, `QuestScrollFrame`, the chat frames, `NUM_CHAT_WINDOWS`, `NUM_PET_ACTION_SLOTS`, `MAX_ACCOUNT_MACROS` | None: read-only | Class colors, default fonts, the quest log's buttons, the chat frames to hook. |
| `LibStub` (LibSharedMedia), `Auctionator.API.v1.GetAuctionPriceByItemID`, `QuestieLoader` | Those addons' own; called through `pcall` | Extra fonts, auction prices, Questie's quest wording. |

## Automated checks

The tests exercise secret values, inaccessible tables, secret nested API fields, secret anchors and cursor positions, failed permission checks, protected and forbidden tooltips, reader and key failures, native health-bar return, and diagnostic redaction (`unit/safe_values.lua`, `unit/safe_integration.lua`, `unit/safe_health_bar.lua`). The `elune-combat` capture replays a spell on cooldown in combat, and `unit/combat_hidden_line.lua` repeats it in every client language. `unit/fade_in_combat.lua` and `unit/cursor_combat.lua` check that the addon never hides the game's tooltip, and moves a fading one off the screen; `unit/hide_in_combat.lua` checks the same of Hide in Combat, and that the tooltip and its panel come back when combat ends. The harness's secret stand-in refuses indexing, concatenation, arithmetic, ordering, length, and `tostring`; it cannot catch `==` comparisons, which were checked by reading the code. Existing captures and editor sample outputs check normal behavior.

## Client verification

1. Enable `/console scriptErrors 1` and `/console taintLog 2`, then `/reload` for a fresh session.
2. Exercise unit and aura tooltips, action buttons, bags and equipment comparisons, quest links, and cursor-follow transitions into and out of combat. Include the native-tooltip modifier, the tooltip details modifier, and the health-bar option.
3. Repeat with the normal addon set, especially tooltip, unit-frame, and skin addons. A clean run with PrettyTooltip alone does not establish compatibility with every other addon.
4. Log out to flush diagnostics and inspect `Logs/taint.log` for blocked or forbidden actions and the originating stack.
5. Restore the previous diagnostic settings afterward; `/console taintLog 0` stops taint logging.

## Client results

On 2026-10-19 two sessions with `/console taintLog 2`, each with several fights alongside EllesmereUI, AtlasLoot, Baganator, Questie, and other addons, logged no blocked action and no taint from PrettyTooltip in tooltip or combat code. Its only entries were two kinds every addon produces: Blizzard's `CloseWindows` reading the `PrettyTooltipEditor` name the addon registers in `UISpecialFrames` (inside `securecall`, on login, logout, and Escape), and the chat frame reading `SLASH_PRETTYTOOLTIP1` and `SLASH_PRETTYTOOLTIP2` to register `/ptip`. The log does not report reads of fields inside the tooltip processor's data tables, so it could neither confirm nor rule out the item pre-call's rewrite of those tables, which has since been removed.

## Sources

Blizzard's exported [FrameScript API documentation](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/FrameScriptDocumentation.lua) defines the secret-value and table-access checks. The `classic_beta` [tooltip processor](https://github.com/Gethe/wow-ui-source/blob/classic_beta/Interface/AddOns/Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua) shows how callbacks are isolated and which line fields it reads after them, and [GameTooltip.xml](https://github.com/Gethe/wow-ui-source/blob/classic_beta/Interface/AddOns/Blizzard_GameTooltip/Classic/GameTooltip.xml) and [GameTooltip.lua](https://github.com/Gethe/wow-ui-source/blob/classic_beta/Interface/AddOns/Blizzard_GameTooltip/Classic/GameTooltip.lua) define its scripts and what `GameTooltip_OnHide` writes. These sources describe engine interfaces, not proof of a clean run on a player's client; optional APIs remain feature-detected.
