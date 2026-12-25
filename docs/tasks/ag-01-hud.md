# Task AG-01: Grimwatch HUD

Owner: Antigravity. Output file: `src/StarterPlayer/StarterPlayerScripts/Hud.client.luau`

Reply with ONLY the complete Luau source, in one ```lua code block. No explanation, no placeholders, no TODOs. Use no tools, run no commands, create no files.

## What to build
One LocalScript that builds the entire HUD in code (ScreenGui in PlayerGui, `ResetOnSpawn = false`, `IgnoreGuiInset = false`) and keeps it in sync with the attributes in the contract below. Mobile first, and good on desktop.

Style: medieval, dark iron and parchment. Near-black translucent panels (16, 14, 18), thin border (92, 74, 50), text (232, 220, 196), ember accent (240, 142, 52), danger (200, 52, 44), king cyan (120, 220, 235). Corners 6px. Headings `Enum.Font.Fondamento`, numbers and body `Enum.Font.GothamMedium`. No image assets: only frames, strokes, gradients and text.

1. **Top centre-left block:** "Night X / Target", phase name with mm:ss countdown, Beacon bar with "Beacon II" and percent (pulse red below 25%), and a thin progress bar to the next Beacon level (hidden at max level). Keep clear of Roblox's own top-left buttons.
2. **Top right:** squire status, one small row per teammate with a health bar and "DOWN"/"DEAD" state.
3. **Bottom centre:** health and hunger bars, then a row with Axe, Sword (dimmed until HasSword), Lantern (with charge bar), and a satchel counter "used/cap" that toggles a small list of carried items.
4. **Bottom right, touch only:** big Swing button, plus smaller Lantern, Eat, Bandage buttons. Do not cover Roblox's jump button (bottom-right corner, about 70 to 120 px). On keyboard, show small key hints instead: LMB Swing, 1 Axe, 2 Sword, F Lantern, Q Eat, B Bandage, Z Palisade, X Torch.
5. **Place buttons:** show "Palisade xN" and "Torch xN" only while the Kit count is above 0.
6. **Forge panel:** centred, opens when `ProximityPromptService.PromptTriggered` fires for a prompt named "ForgePrompt". Lists every Config.Recipes entry with name, info, cost as "have/need" per ingredient (red if short), and a Craft button that is disabled when unaffordable. Refreshes live. Hide owned upgrades: Sword when HasSword, Satchel2 when SatchelCap >= 15, Satchel3 when SatchelCap >= 30; show Satchel3 only once SatchelCap is 15. Close button. Must fit a 375 px tall landscape phone, so use a ScrollingFrame.
7. **Vow panel:** when VowOffer > 0 show the two choices from Config.Vows[VowOffer] with a countdown to VowEndsAt. Hide it after the player votes or when VowOffer returns to 0.
8. **Bell vote line:** while BellOpen and BellVotes > 0 show "Bell: votes/needed".
9. **Notifications:** stacked toasts under the top block from `Notify`, coloured by kind, max 4, fade after 4 seconds.
10. **Downed / dead overlay:** Status "Downed" shows "You are down" with the time left. "Dead" shows "You will return at dawn".
11. **End screen:** on `RunEnded` show "Dawn breaks. Grimwatch stands." or "The Beacon has gone dark.", nights survived, and a countdown to the next run. Hide when Phase becomes "Day" or "Waiting".

## Rules
- Input for keyboard and gamepad is handled by another script. Your buttons fire the `Action` remote on `Activated`.
- Choose touch or desktop layout from `UserInputService.PreferredInput` and update on its change signal. Do not use TouchEnabled.
- Compare times with `workspace:GetServerTimeNow()`. One loop at 5 updates per second is enough for countdowns; everything else uses attribute change signals.
- Attributes may be nil at first: always supply defaults. Use WaitForChild for RunState, Remotes and Config.
- Do not write any gameplay logic, change any attribute, or require anything except Config.
- Use UIScale so it fits from 667x375 up to 1920x1080.
- `--!strict` not required. The code must run without errors on current Roblox. Avoid deprecated APIs.
