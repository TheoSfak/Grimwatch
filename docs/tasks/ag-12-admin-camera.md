# Task for Antigravity: the admin cameras (`AdminCamera.client.luau`)

Write ONE complete Luau LocalScript (StarterPlayerScripts). Reply with the code only, in one ```luau block. No explanations.
It runs for every player but does nothing until the server sets an attribute on the LOCAL player. The server decides who may.
It must never break when something is missing: use FindFirstChild and checks.

## What it gets and sends
- Attribute `Spectating` on the local player (number, UserId of the watched player, nil = off). Negative ids exist in tests.
- Attribute `Filming` on the local player (true or nil).
- `ReplicatedStorage.AdminRemote` (RemoteEvent, use WaitForChild). To stop, send `AdminRemote:FireServer("spectate off")` or `AdminRemote:FireServer("film")`; the server then clears the attribute. Never clear the attributes here. Send a stop at most once a second.
- The server clears both when the own body falls. Only one of the two is on at a time; when the attribute changes, end the old mode first.
- `Screen = require(ReplicatedStorage:WaitForChild("Screen"))`: `Screen.touch()` true on a phone, `Screen.fit(gui, rootFrame)` keeps a full-size root frame at the right scale (call once).

## Own controls
In both modes the own body stands still: `controls = require(Players.LocalPlayer.PlayerScripts.PlayerModule):GetControls()` (WaitForChild with a timeout, in task.spawn), `controls:Disable()` at the start, `controls:Enable()` at the end, but only if the attribute `Status` of the local player is not "Downed".

## Spectate
- Each frame (RenderStepped): find the player by UserId; if the character has a Humanoid and `workspace.CurrentCamera.CameraSubject` is something else, set `CameraType = Custom` and `CameraSubject = that humanoid`. The usual camera then turns and zooms by itself. The body can stream in late: just try again next frame.
- If that player has left: send the stop.
- A small bar, top middle (y offset 44, AnchorPoint 0.5, 0), one line: "Watching <DisplayName>" and a button "Stop" (56 x 32) at its right.
- At the end give the camera back: `CameraType = Custom`, `CameraSubject = own humanoid`.

## Film: a free camera with a clean screen
Start: `CameraType = Scriptable`, begin at the current camera CFrame and FieldOfView. Set CameraType to Scriptable again each frame if something changed it.
Move, all smooth (exponential damping: position rate 5, turning rate 9, so shots glide):
- PC: W A S D along the view, E up, Q down, right mouse button held (MouseBehavior LockCurrentPosition while held) turns, mouse wheel changes the speed (3 to 80 studs a second, start 16, factor 1.2 a step), Z and C change FieldOfView (20 to 90, 25 a second), Shift held = 2.5 times as fast. Not while a TextBox has the focus. X stops.
- Gamepad: left stick moves, right stick turns, R2 up, L2 down, ButtonB stops.
- Touch: a finger that begins on the left 45% of the screen moves (offset from where it began, full speed at 60 pixels, along the view, so looking up and moving ahead goes up), a finger on the right turns (0.35 degrees a pixel). Two quick taps (within 0.35 s, each shorter than 0.2 s and less than 12 pixels of movement) show the help line with the Stop button again.
- Pitch between -85 and 85 degrees, no roll. `dt` at most 0.1.
- The camera stays within 150 studs of the own HumanoidRootPart (clamp the target position), because only the land around the body is loaded.
Use UserInputService.InputBegan / InputChanged / InputEnded, and IsKeyDown for held keys. Disconnect all of it at the end and set MouseBehavior back to Default.

Clean screen while filming. Everything must be exactly as before afterwards:
- Other scripts switch `Enabled` of their ScreenGuis while this runs, so do NOT touch `Enabled`. Instead move every child of PlayerGui that is a ScreenGui or BillboardGui (but not the own gui of this script) into a Folder "FilmStore" in ReplicatedStorage (made by this script), also those added later (PlayerGui.ChildAdded, task.defer). At the end move all of them back to PlayerGui (pcall each).
- Every BillboardGui under workspace, also new ones (workspace.DescendantAdded): remember the old value of `PlayerToHideFrom`, set it to the local player; at the end set it back.
- Names over heads: every Humanoid of a player character: remember and set `NameDisplayDistance = 0` and `HealthDisplayDistance = 0`, also for characters that come later (check all players once a second); set back at the end.
- `ProximityPromptService.Enabled = false`, back to the old value at the end.
- Core screens: for PlayerList, Health, Backpack, Chat, EmotesMenu, SelfView: remember `StarterGui:GetCoreGuiEnabled(type)`, switch off, set back at the end (pcall). `StarterGui:SetCore("TopbarEnabled", false)` and true at the end (pcall).
- `TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")`: remember and set Enabled = false, set back at the end.
Help line: bottom middle (AnchorPoint 0.5, 1, y offset -18), shown for 5 s at the start, then it fades away completely (the picture must be clean), and again for 4 s when H is pressed or after the two taps. Text on PC: "WASD move   E Q up, down   right mouse turn   wheel speed   Z C zoom   H help   X stop". On touch: "Left thumb moves, right thumb turns. Tap twice for this", with a button "Stop" (64 x 40) beside it. The button works only while it is visible.

## Style
Panel (16,14,18) with transparency 0.2, corner 8, thin stroke (92,74,50), text (232,220,196), font Montserrat 14 (Font.fromEnum(Enum.Font.Montserrat)), buttons (26,22,28) with the same stroke.
One ScreenGui "AdminCamera": ResetOnSpawn false, ScreenInsets CoreUISafeInsets, DisplayOrder 58. Fades by the transparencies of the labels, no CanvasGroup. It must fit a phone of 666 x 374.
RunService:BindToRenderStep("AdminCamera", Enum.RenderPriority.Camera.Value + 2, ...) only while a mode is on, unbound at the end. Tabs. Short comments in plain English.
