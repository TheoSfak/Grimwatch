# Task for Antigravity: first-time tips and the "?" book (`Book.client.luau`)

Write ONE complete Luau LocalScript (StarterPlayerScripts). Reply with the code only, in one ```luau block. No explanations. Do not use any tools, do not read or write files.
A medieval survival game on Roblox (lobby and match are the same place, so this script runs in both). The first time a player meets something, a small card with a picture tells them one useful thing. Everything met stays in a small book behind a "?" button. It must never break when something is missing: FindFirstChild and checks everywhere, things far away are not loaded (streaming).

## Data
- `Tips = require(ReplicatedStorage:WaitForChild("Tips"))`: array of `{ Id, Title, Text, Picture = { Item = id } | { Model = name } | { Sign = emoji }, Urgent = true? }`.
- `Config.Deeds` (Config module in ReplicatedStorage): array of `{ Id, Name, Info, Charm, Color }`, things worth remembering.
- Attributes on the LOCAL player, set by the server: `Met` = comma separated Tip ids, `Deeds` = comma separated Deed ids. nil = not loaded yet: show no tips and no "?" button until `Met` is there.
- When a tip has been shown: `ReplicatedStorage:WaitForChild("Profile"):FireServer("Met", id)` (a RemoteEvent). The server then updates `Met`. Also remember it locally at once, so that it never shows twice.
- `require(ReplicatedStorage:WaitForChild("Mode")).isLobby()` (yields, returns boolean): in the lobby there are no tips, only the book. Only when it is false: `RunState = ReplicatedStorage:WaitForChild("RunState")`.

## Pictures
`ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))`. `ItemLook.picture(frame, itemId)` puts a ViewportFrame into the frame. For a Model: `ItemLook.picture(frame, ReplicatedStorage.Models[name]:Clone())` (check that it exists). For a Sign: a TextLabel with the emoji, TextSize 30.

## When a thing is met (check 3 times a second, only while the own attribute `Status` is "Alive")
pos = own HumanoidRootPart position, flat = distance in x and z.
- Lantern: RunState `Phase` is "Night" and own attribute `LanternOn` is not true.
- Wolf / Bear / Goblin / Orc / Raider: a Model in `workspace.Enemies` closer than 45 with the name Wolf or AlphaWolf / Bear / Goblin / Orc / Oathbroken, and its attribute `Dead` is not true.
- King: `workspace:FindFirstChild("HollowKing")` closer than 90.
- RawMeat, Berries, Pelt, Iron, Coal, Copper, Gold, Powder, Sigil: own attribute `Inv_<Id>` > 0.
- Cold: own attribute `Cold` >= 35. Rain: RunState `Raining` is true.
- Fog: `pos` flat distance to (0,0) > RunState `WorldRadius` - 25.
- Friend: another player with attribute `Status` == "Downed" whose character is closer than 150.
- House: a Model in `workspace.Houses` whose pivot is closer than 34 (flat).
- Bell: RunState `BellOpen` is true and flat distance to (-19, 14) < 30.
- Child: a Model named "Cave" in `workspace.Children` closer than 90 (flat).
- Stone: a child of `workspace.World.Oathstones` (Model, use GetPivot) closer than 32 (flat).
Do not scan folders for ids that are already met.

## The card
- One at a time. After one is gone, wait 5 s before the next. The queue: Urgent first, then in the order in which they were met. When its turn comes and it is an Urgent one, or Rain, whose condition is no longer true: drop it without marking it as met (it can come again).
- No new card while a window is open (own `CraftTableGui.Panel.Visible`, the book) or while the own Status is not Alive. If the player falls, the card disappears.
- Shown for 7 s, 9 s for texts longer than 60 characters. A tap on it closes it. It counts as met when it was visible for at least 1.5 s.
- Look: at the left edge, below the "?" button: a panel 236 wide, height by content (AutomaticSize Y), corner 8, dark iron Color3.fromRGB(16, 14, 18) with transparency 0.12, border 1 px Color3.fromRGB(92, 74, 50), and a 3 px gold strip Color3.fromRGB(245, 204, 92) at its left side. Inside: the picture 46 x 46 at the left, then title (Fondamento 18, gold) and text (GothamMedium 14, Color3.fromRGB(232, 220, 196), wrapped). It slides in from the left in 0.25 s and out again (TweenService).
- It must not catch touches outside its own area, and it must stay above y = 62% of the screen, because the touch stick is below.

## The "?" button and the book
- Own ScreenGui "Book" (ResetOnSpawn false, IgnoreGuiInset false, ZIndexBehavior Sibling, DisplayOrder 6), a root Frame scaled by the shared module: `local uiScale, scaleChanged = Screen.fit(gui, root)` with `Screen = require(ReplicatedStorage:WaitForChild("Screen"))`; root: AnchorPoint and Position 0.5, BackgroundTransparency 1. Screen.fit sets its size, so offsets inside root are pixels on a small phone (about 474 x 270 there).
- Button: round, 38 x 38, position (10, 8) from the top left, "?" in Fondamento 22 gold on the dark panel colour with transparency 0.25 and the 1 px border. A small ember dot at its corner while something new is in the book that was not looked at in this session. On a computer (`not Screen.touch()`) the key N opens and closes the book as well (UserInputService.InputBegan, not when a text box has the focus or the event was processed). Hidden while RunState `Phase` is "Ended" or own attribute `AtCard` is true.
- The book: a centred panel, width min(520, root width - 20), height min(330, root height - 16), above it nothing dark. Title row: "Watcher's Book" (Fondamento 22), a close button "X" (40 x 34) at the right, and two page buttons "Met  7 / 24" and "Deeds  1 / 4" (height 32, chosen one ember background Color3.fromRGB(240, 142, 52) with dark text).
- Page Met: a scrolling list, two columns when the panel is at least 440 wide, otherwise one. Met things first: picture 40 x 40, title 16, text 13 wrapped. Not met ones: one row per thing with a "?" in the picture box and the dim text "Not met yet" (Color3.fromRGB(148, 138, 122)). Build the pictures only when the book is opened for the first time, 3 per frame, and keep them.
- Page Deeds: one row per deed: a round 34 x 34 disc in the deed's Color (dark grey when not done) with a check mark when done, its Name (Fondamento 17), Info (13), and when done also "On your lantern: <Charm>" in gold 13.
- Update when `Met` or `Deeds` change while it is open. Closes with X, N, ButtonB on gamepad, or when the own Status changes away from "Alive" in a match.
- Gamepad: when the book opens and `UserInputService.PreferredInput == Enum.PreferredInput.Gamepad`, select the close button with GuiService.SelectedObject.

Style of the code: short comments, small functions, tabs, no type annotations needed, no deprecated APIs, no image assets, never change attributes. Never create instances every frame.
