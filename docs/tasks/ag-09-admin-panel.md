# Task for Antigravity: the admin panel

Write ONE client script, `src/StarterPlayer/StarterPlayerScripts/AdminPanel.client.luau`. Answer with the script only, in one ```lua block. Use no tools. Plain Luau, tabs, short comments in simple English, no `--!strict`. At most 480 lines. No `...` or TODO.

## What the server does (it exists, do not write it)
`ReplicatedStorage:WaitForChild("AdminRemote")` is a RemoteEvent. All rules are checked on the server. The panel only builds one line of text and sends it: `AdminRemote:FireServer("give id:123 Log 5")`. No slash in front.
From the server, `OnClientEvent(kind, ...)`:
- `"Role", role, commands`: role is `"Owner"`, `"Admin"` or `""`. commands is a list of `{ Name, Args, Info, Tab, Owner }`. `Args` is a list of argument kinds in order, see below. `Tab` is `"People"`, `"Me"`, `"World"` or `"Talk"`. The list holds only what this person may use here. It can come again at any time (someone lost the role, a new run): rebuild everything. With role `""` nothing at all may be visible, no button either.
- `"Reply", ok, text`: the answer to the last command. Show it in the footer, green or red, for 6 seconds.
- `"List", title, rows`: rows is a list of strings. Show it in a scrolling list over the grid, with a Back button.
- other kinds: ignore.

Argument kinds:
- `player`: the target picked at the top. Send `me`, `all` or `id:<UserId>`.
- `other`: like player, but `me` and `all` are not possible. If one of them is picked, say "Pick a player first" in the footer and send nothing.
- `name`: a Roblox username that is typed.
- `text`: free text to the end of the line. Always the last one.
- `reason`: the same, but may be empty.
- `item`, `creature`, `thing` (item or creature), `stock` (an item of the stockpile or `all`): picked from a list of names.
- `amount`, `level`, `night`, `minutes`, `days`, `speed`: a whole number.
- `phase`: `day` or `night`.
Names for the pickers: `require(ReplicatedStorage.Config)`. Items: every key of `Config.Items` (label `.Name`), then every entry of `Config.Recipes` with `Kind` `"Gear"`, `"Place"` or `"Kit"` that is not already an item (value `.Id`, label `.Name`). Creatures: `Wolf, AlphaWolf, Bear, Goblin, Orc, Oathbroken`. Stock: `all` and `Config.StockItems`. Send the Id, never the label.

## The screen
A phone comes first: 640 x 300 pixels in landscape is the smallest screen, and the game must stay visible beside the panel.
- A small button "Admin" (56 x 30). Constants for its place at the top of the script: `AnchorPoint (1, 0)`, `Position UDim2.new(1, -8, 0, 4)`. `F2` does the same as the button. Ignore F2 while someone types in a TextBox (`gameProcessed`).
- The panel: at most 330 wide and 280 high, at the right side, vertically centred. Rows from the top:
  1. Title "Admin" (Fondamento 20), the role behind it in small dim letters, X at the right (at least 40 x 34).
  2. Target: a button with "Target: Me". It opens a list: Me, Everyone, then all players of the server by DisplayName and @Name. Follow PlayerAdded and PlayerRemoving. If the picked one leaves, go back to Me.
  3. Tabs People, Me, World, Talk. Leave out a tab without commands.
  4. A ScrollingFrame with a grid of buttons in two columns, 38 high: one per command of that tab, text `Name` with a capital letter, `Info` small below it (cut off at the end). A command that only the owner has gets a thin gold border.
  5. Footer: the last answer, one line that may wrap to two.
- A tap on a command without arguments, or with only `player` or `other`, sends it at once. Otherwise the grid is replaced by a form: name and Info on top, one row for each further argument (a picker button that opens a searchable list, or a TextBox with a fitting placeholder; numbers start with 1, `minutes` with 10, `days` with 1), then "Send" and "Back". After sending stay in the form, so it can be sent again.
- `ban`, `unadmin`, `clear` and `kick` need a second tap: the button turns red and says "Sure?" for 3 seconds.
- Fire at most 3 commands a second.

## Style
Colours: panel 16,14,18; card 26,22,28; border 92,74,50; text 232,220,196; dim 148,138,122; ember 240,142,52; gold 245,204,92; red 200,52,44; green 92,174,102. Corners 6. Body font GothamMedium 13, never below 11.
`local Screen = require(ReplicatedStorage:WaitForChild("Screen"))`: `Screen.scale(gui)` gives the scale for a UIScale in the panel. Set it again when `gui.AbsoluteSize` changes. The scaled panel must never be higher than the screen minus 16 pixels: lower the scale if needed.
ScreenGui: `ResetOnSpawn = false`, `DisplayOrder = 60`, `ZIndexBehavior = Sibling`, `Name = "AdminGui"`.
The script runs in the lobby and in a run, so do not use `RunState` or `Remotes`.
