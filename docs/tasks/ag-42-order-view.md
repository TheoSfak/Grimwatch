# Task for Antigravity: the window of the orders

Use no tools and run no commands. Everything you need is in this message. Reply with exactly ONE ```luau block: the complete `OrderView.client.luau`. No other text.

The game: Grimwatch, a medieval co-op survival game on Roblox for 1 to 5 players, phone first, low-poly, dark but never gory. New: the Orders. Six roles, each with ONE ability and ONE price. They are opened only by playing (never with Robux), there are no levels, and nobody is simply stronger. A player may also ride with no order.
Rules for the code: tabs, short comments, no type annotations, no deprecated APIs, no images, no meshes other than the ones named here, no third-party assets, no emojis on the screen.

`Config.Orders` (ReplicatedStorage.Config), an array in this order, each { Id, Name, Ability, Price, Open = { Kind, Count, Text }, Color }:
1 Woodsman "Woodsman" - "Trees fall in half the blows" / "Your blows hurt foes 30% less" - open: Nights 1 "Live through a night" - Color 122,160,84
2 Healer "Healer" - "Friends rise twice as fast. Bandages heal half as much again" / "Carries no guns" - Care 10 "Use bandages, or bring friends back" - 226,222,206
3 WolfFriend "Wolf-Friend" - "A wolf walks and fights at your side" / "Wears no armour better than leather" - Wolves 25 "Strike down wolves" - 150,150,164
4 Shieldbearer "Shieldbearer" - "Rides out with a shield. Who strikes it is stunned" / "Walks 10% slower" - Raids 3 "Live through raids" - 90,132,200
5 Lamplighter "Lamplighter" - "The Gloom cannot hurt you while your lantern burns" / "Blows hurt you 20% more" - Children 3 "Bring lost children home" - 245,190,90
6 Outrider "Outrider" - "Runs faster, and twice as long" / "3 slots less in the bag" - Shards 2 "Win shards of the crown" - 200,96,70

LocalScript in StarterPlayerScripts. It runs in the lobby and in the keep. The server decides everything, this script shows it and asks. Another script translates every TextLabel and TextButton by its Text, so use whole sentences exactly as written here and never build one from pieces, except numbers.
Modules: `ReplicatedStorage.Screen`: `Screen.touch()`, `Screen.phone(gui)`, `Screen.fit(gui, root)` (gives the frame `root` that fills `gui` the right scale and keeps it; after that 44 pixels are always enough for a finger). `ReplicatedStorage.OrderLook.crest(parent, id, size)` draws the crest of an order as a Frame named "Crest" (id "" = an empty ring).
LocalPlayer attributes (can be nil or come later): `Order` string (the chosen id, "" = none), `Orders` string: ids that are open, with commas; `OrderCounts` string like "Nights=1,Care=4,Wolves=12,Raids=0,Children=1,Shards=0"; `AtCard` boolean: the end card of a run is on the screen.
`ReplicatedStorage.RunState` attribute `Phase`: "Lobby", "Day", "Night", "Ended", "Waiting".
`ReplicatedStorage.Remotes.Order` (RemoteEvent): FireServer("Take", id or ""), OnClientEvent("Open", id) when an order has just been opened for the player, OnClientEvent("Show") when they pressed the book in the camp.

Colours: panel 16,14,18; card 28,24,30; border 92,74,52; text 232,220,196; dim 150,140,124; ember 240,146,52; gold 245,204,92; good 126,200,120; price 236,128,104. Fonts: Fondamento for titles, GothamMedium for the rest, never smaller than 13. UICorner 8.

## 1. The button
Only while Phase is "Lobby" (not in the keep). A round button of 44 pixels at the left edge, 12 from the edge, right under the "?" button that stands there at the top left (its middle is about 92 pixels from the top on a PC; put yours at y = 134 on a PC, 108 on a phone, measured without the scale of Roblox's top bar), background 16,14,18 at 0.35, with the crest of the current order (30). A small gold dot at its corner while an order is open that the player has never looked at in this session. ScreenGui "OrderButton", IgnoreGuiInset true, ResetOnSpawn false.

## 2. The window
ScreenGui "Orders", IgnoreGuiInset true, DisplayOrder 20. Opens with the button, with "Show", closes with the X (44 x 44), with a tap beside it, with Escape-like gamepad B, when Phase leaves "Lobby". It opens and closes in 0.18 s. Dark cover at 0.5. In the middle a panel, at most 720 x 420 and never more than 94% of the screen (after Screen.fit). Title "Choose your order" and under it, small: "One gift, one price. Only what you live through opens them".
Six cards in a grid of 3 x 2 (on a phone in landscape too, so keep them low: about 150 high on a PC, 112 on a phone): crest at the left (40, on a phone 30), Name (Fondamento 20), Ability in good, Price in price (13, wrapped, TextWrapped, no truncation: longest is about 60 characters, Greek is up to 30% longer, so leave three lines each on a PC; on a phone the card shows only crest, name and state, and one line area under the grid shows Ability and Price of the card that is selected). Under it the state: open: nothing; chosen: "Chosen" in gold and a gold border; not open: Open.Text in dim with a thin bar and "4 / 10" at its right, crest and name at 45% transparency.
A tap selects a card (border ember). At the bottom right one big button (220 x 48): "Take this order" for an open one, "Ride without an order" (outlined) when the selected card is the chosen one, "Still closed" (not active, dim) for one that is not open. It sends "Take" and waits for the attribute `Order` to change (at most 3 s without further presses). At first the chosen one is selected, or else the first open one, or else the first. Gamepad: GuiService.SelectedObject works on the cards and the button.

## 3. Opened
On "Open": wait until nothing else of this kind is shown (own queue), then for 5.5 s in the upper third (y = 0.24 of the screen), without a panel and without stopping the fight: the crest (64) that lands with a small bounce, Name (Fondamento 30, in its colour), "This order is open to you now" (GothamMedium 15), and "Choose it in the camp, before the next ride" (13, dim). It fades out. ScreenGui "OrderOpened", DisplayOrder 6, IgnoreGuiInset true.

## 4. Near it, on the end card
While AtCard is true: one slim line at the bottom of the screen (12 pixels above the edge, centred, 34 high, at most 420 wide, panel colour at 0.15, corner 8): the crest (22) of the closed order the player is nearest to (highest count / Count; when all are at 0 the first closed one), its Open.Text (13), a bar of 90 x 6 and "7 / 10". When one was opened in this run, the line shows that one instead: its crest, "This order is open to you now" in gold. Nothing when all six are open. ScreenGui "OrderNear", DisplayOrder 60, IgnoreGuiInset true. On a phone with less than 330 pixels of height do not show it when it would cover a button of the end card: PlayerGui.EndCard has a Frame "Card" somewhere inside; compare AbsolutePosition and AbsoluteSize and hide the line if they overlap.

Clean up every connection of things that close. No work per frame while nothing moves.
