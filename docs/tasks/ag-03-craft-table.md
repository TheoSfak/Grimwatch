# Task AG-03: Craft Table menu

Owner: Antigravity. Output file: `src/StarterPlayer/StarterPlayerScripts/CraftTable.client.luau`

Reply with ONLY the complete Luau source, in one ```lua code block. No explanation, no placeholders, no TODOs. Use no tools, run no commands, create no files.

One LocalScript that builds its own ScreenGui (`ResetOnSpawn = false`, `DisplayOrder = 5`) with the Craft Table menu. It replaces the old Forge panel of the HUD. The Config source is below: read recipes, table upgrades and item names from it, never hard-code them.

## Behaviour
- Opens when `ProximityPromptService.PromptTriggered` fires for a prompt named "CraftPrompt" and the triggering player is the local player. Parameters: `(prompt, playerWhoTriggered)`.
- Closes with the X button, with a second press of the prompt, when the player is further than 20 studs (flat distance) from the prompt's part, when player attribute `Status` is not "Alive", or when RunState `Phase` is not "Day" or "Night".
- Header: "Craft Table" and "Level II" (from RunState `TableLevel`, 1 to 5), then one line with the stockpile: every id of Config.StockItems as "Name count", from RunState `Stock_<Id>`.
- First card, highlighted: "Upgrade to level III" with the cost of `Config.TableUpgrades[level + 1]`, one short line naming what the next level unlocks (recipe names of that level, joined by commas, wrapped), and an Upgrade button. Hidden at level 5. Fires `Action:FireServer("UpgradeTable")`.
- Then every recipe grouped under small headings "Level I", "Level II"... in Config order. A recipe of a higher level than the table is dimmed, shows its name, info and cost, and has "Locked" instead of a button.
- Costs as "Name have/need", red when short. The Craft button is disabled when unaffordable. Craft fires `Action:FireServer("Craft", recipe.Id)`.
- Kind "Gear": hide it when the player attribute `Own_<Id>` is true. If it has `After`, hide it until `Own_<After>` is true.
- Kind "Build": count is RunState `Built_<Id>` (number, may be nil = 0). When it reaches `Max`, show "Built" instead of the button. If Max > 1, show "count/Max" after the name.
- Kind "Kit": if player attribute `Kit_<Id>` > 0 show "You have N" in dim text after the name.
- Everything refreshes live from attribute change signals. Use one shared refresh that is deferred, so many changes in one frame refresh once.

## Style
Medieval, dark iron and parchment. Near-black panels (16,14,18), card (26,22,28), 1px border (92,74,50), text (232,220,196), dim text (148,138,122), ember (240,142,52), short on material (255,92,80), good (92,174,102). Corners 6px. Headings `Enum.Font.Fondamento`, body and numbers `Enum.Font.GothamMedium`. No images. Panel about 460 x 340 in the middle of the screen, cards in a ScrollingFrame with AutomaticCanvasSize. Buttons at least 72 x 34. Put a UIScale on the panel so it fits from 667x375 up to 1920x1080, a bit larger on big screens (max 1.4).

## Rules
- Attributes may be nil at first: always use defaults. WaitForChild for `ReplicatedStorage.RunState`, `ReplicatedStorage.Remotes.Action`, `ReplicatedStorage.Config`.
- No gameplay logic, never set an attribute, require only Config. No deprecated APIs. No errors at start.
