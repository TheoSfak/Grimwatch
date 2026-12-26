# Task AG-04: the Map

Owner: Antigravity. Output file: `src/StarterPlayer/StarterPlayerScripts/Map.client.luau`

Reply with ONLY the complete Luau source, in one ```lua code block. No explanation, no placeholders, no TODOs. Use no tools, run no commands, create no files.

One LocalScript that builds its own ScreenGui (`ResetOnSpawn = false`, `DisplayOrder = 3`) with a small round map and a large one. Nothing is visible until RunState attribute `Built_Map` is 1 or more (it goes back to 0 or nil when a new run starts).

## World facts
- The Beacon stands at x = 0, z = 0. The land is a circle around it. RunState `WorldRadius` (number, up to 370) is how far the land is open, beyond it is deadly Gloom. RunState `SafeRadius` (number, up to 122) is how far the Beacon's light reaches. RunState `BeaconFuel` 0 means the light is out: then do not draw the light circle.
- North is -Z and is up on the map. +X is right.
- Landmarks (name, x, z): Watchtower -92 -62, Broken Cart 72 86, Old Shrine 130 -130, Graveyard -150 140, Fallen Fort 30 -285, Raider Camp 275 60. Draw a landmark only when its distance from 0,0 is less than WorldRadius.
- RunState `Squire` "Lost", "Following" or "Safe": while "Lost" and the shrine is inside WorldRadius, mark the shrine with "?".

## Small map
- Round, 132 px, left edge of the screen, vertically at 45% (the top centre, top right and bottom are taken by the HUD, the Roblox buttons are top left). Shows 110 studs around the player, the player is always in the centre as a small triangle or arrow that turns with the character's look direction.
- Draws: open land, light circle, edge of the Gloom, Beacon dot (ember), landmarks as small dots, teammates as named dots (only `Status` attribute "Alive" or "Downed"; downed = red). Beacon and teammates that are out of range stick to the edge. Everything else out of range is hidden.
- Clip circles and dots correctly: a CanvasGroup with a UICorner of 1 scale clips its children.

## Large map
- Opens and closes with the M key and by tapping the small map (`Activated` of a transparent TextButton). For the key use an InputContext with an InputAction of type Bool and an InputBinding with KeyCode M, parented under the script; handle `Pressed`.
- Centred, 420 px, whole land to scale up to radius 380, landmark names, all players with names, a light circle, the Gloom as dark ring. Close button X, at least 28 px.

## Style
Parchment map: land (104,92,66), Gloom (16,14,18), light circle (240,142,52) with 0.75 transparency and a 1px stroke, border (92,74,50), text (232,220,196), ember (240,142,52), danger (200,52,44), own marker (232,220,196). Headings `Enum.Font.Fondamento`, small text `Enum.Font.GothamMedium`. No image assets. UIScale so it fits from 667x375 up to 1920x1080.

## Rules
- Reuse the same frames, never create new ones each update. Update positions 15 times per second at most, only while visible.
- Attributes and characters may be nil at any time: always check. WaitForChild for `ReplicatedStorage.RunState`.
- No gameplay logic, never set an attribute, require nothing. No deprecated APIs. No errors at start.
