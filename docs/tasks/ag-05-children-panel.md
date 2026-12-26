# Task AG-05: Lost children panel

Owner: Antigravity. Output file: `src/StarterPlayer/StarterPlayerScripts/LostChildren.client.luau`

Reply with ONLY the complete Luau source, in one ```lua code block. No explanation, no placeholders, no TODOs. Use no tools, run no commands, create no files.

One LocalScript with its own ScreenGui (`ResetOnSpawn = false`, `DisplayOrder = 2`, `IgnoreGuiInset = false`). It shows the four lost children of the game and guides the players to them. `Config.Children` (list of 4) has for each: `Name`, `Color`, `Level` (Beacon level that reveals the cave), `Keeper`, `Keepers`, `Gift` (what the child does once home, e.g. "tends the fire, so it burns slower").

## State (attributes on ReplicatedStorage.RunState, may be nil at first)
- `Child1` to `Child4` (string): "Hidden" (land not open yet), "Lost" (locked in the cave, no key yet), "Key" (the team has the key), "Free" (cage open or dropped on the way, waits to be carried), "Carried", "Safe".
- `Child1X`, `Child1Z` ... `Child4X`, `Child4Z` (numbers): current position, set unless Hidden.
- Player attribute `Carrying` (number, 0 or nil = none, else 1 to 4): which child this player carries.

## Panel
Top right corner: right edge 10 px, top 8 px, 204 x 60 px, before scaling. Use a UIScale on a full-size root frame exactly like this, so it lines up with the existing HUD: `s = math.clamp(math.min(size.X / 880, size.Y / 480), 0.65, 1.35)` with size = ScreenGui.AbsoluteSize, `uiScale.Scale = s`, `root.Size = UDim2.fromScale(1 / s, 1 / s)`, root centred with AnchorPoint 0.5.
Four chips side by side, one per child:
- A round 30 px medallion with a border in the child's colour and the first letter of the name. Hidden: dark, letter "?" and dim border. Lost: dark with coloured letter. Key: a small key made from two or three frames in the corner. Free or Carried: filled with the child's colour at half strength, gently pulsing. Safe: filled, full strength.
- Under it 11 px text: Hidden "Fire IV" (Roman numeral of its Level), Lost / Key / Free: distance from the local player in studs, like "214", Carried: "Carried", Safe: "Home" in green (92,174,102).
- For Lost, Key and Free: a small arrow or pointer that circles the medallion and points to the child, relative to where the camera looks (up on the screen = straight ahead). Made from frames, no images.

## Carry banner
While the local player's `Carrying` is above 0: a small panel at the top of the lower third of the screen (centre x, y = 0.66 of the screen, nothing else is there): "Carry <Name> back to the light", and the distance to the Beacon at 0,0 with the same kind of pointer.

## Big moment
When a child's state changes to "Safe" (not at the first read), show for 5 seconds a centred card at y = 0.3: "<Name> is home", below it "<Name> <Gift>" and "+1 night at every dawn". Fade and slide in and out with TweenService. Queue them if two happen together.

## World marker
For a child in state "Lost", "Key" or "Free" within 160 studs of the local player: a BillboardGui (AlwaysOnTop, own holder part or attachment at X, 14 studs above ground height y = 1.8, Z) with the child's name and state ("Locked: defeat the keepers", "Unlock the cage", "Pick up <Name>") in the child's colour. Hidden when closer than 12 studs. Create the four once and reuse them.

## Style
Medieval, dark iron and parchment. Panels (16,14,18) at 0.15 transparency, 1 px border (92,74,50), text (232,220,196), dim (148,138,122), ember (240,142,52). Corners 6 px. Headings `Enum.Font.Fondamento`, numbers and small text `Enum.Font.GothamMedium`. No image assets.

## Rules
- Update pointers and distances at most 15 times per second. Never create instances in the update loop.
- Characters and attributes may be nil at any time: always check. WaitForChild for `ReplicatedStorage.RunState` and `ReplicatedStorage.Config`.
- No gameplay logic, never set an attribute, require only Config. No deprecated APIs. No errors at start.
