# Task for Antigravity: what players see in the catacombs (`CatacombView.client.luau`)

Write ONE complete Luau LocalScript (StarterPlayerScripts). Reply with the code only, in one ```luau block. No explanations.
The server decides everything. This script only draws. It must never break when something is missing: use FindFirstChild and checks.

## What it gets
- `ReplicatedStorage.Remotes.CryptFx` (RemoteEvent, use WaitForChild). `OnClientEvent(name: string, data: table)`:
  - "Ring" { At: Vector3, Warn: number, Speed: number, Reach: number }: during `Warn` seconds an orange glow grows on the floor under the boss, then a thin glowing ring runs outwards from radius 3 to `Reach` at `Speed` studs a second. Players jump over it, so its edge must be easy to read: 2 thick, 1.6 high, 24 straight segments.
  - "Arc" { CFrame: CFrame, Radius: number, Angle: number (degrees, whole), Warn: number }: a flat red sector on the floor in front of the CFrame (its LookVector), brighter until the blow, then a short white flash and gone.
  - "Drop" { At: Vector3, Radius: number, Warn: number }: a flat red circle on the floor whose inner circle fills until the blow. During the last 0.45 s a stone bell (clone of `ReplicatedStorage.Models.Bell`, scaled 1.8, grey) falls on it from 22 studs above, then a dust burst (ParticleEmitter, 14 particles), and it fades away in 0.6 s.
  - "Quake" { Strength: number, Seconds: number }: camera shake, soft, through Humanoid.CameraOffset of the own character, set back to zero afterwards.
  - "Stones" { Spots: {Vector3} }: a rock (clone of `ReplicatedStorage.Models.Rock`) falls on each spot with dust, lies there 3 s and fades.
- Attributes on `ReplicatedStorage.RunState`: `CryptState` (string: "Locked", "Ready", "Open", "Boss", "Collapse", "Closed"), `CryptRoom` (string: name of the deepest open room), `CryptEndsAt` (number, server time, 0 = none), `CryptLeft` (number: creatures left in the room).
- Attribute on the local player: `Below` (boolean): the player is in the catacombs. All the screens show only then.
- The boss: a Model with the attribute `Boss` = true somewhere under `workspace.Enemies`, attributes `BossName` (string), `Life` (0 to 1), `Ward` (boolean: his bronze ward holds), `Stage` (1 or 2).

## What it shows
1. Room card, top middle, under the day clock (y offset 40, AnchorPoint 0.5, 0): the room name in the font Fondamento, below it small "3 creatures left" or "The way is open". It fades to 40% after 4 s without a change. Hidden when the boss bar or the collapse shows.
2. Boss bar at the same place: name (Fondamento, 20), a bar 320 x 12 (at most 70% of the screen width), red (200,52,44), smooth. With the ward the bar is bronze (196,140,70) and below stands "Light the braziers to break his ward". Without the ward: "The ward is broken. Strike!" in ember orange (240,142,52). At stage 2 the frame of the bar pulses.
3. Collapse: a red card "The roof comes down!  0:38" and below "Run back to the stairs", counting down from `CryptEndsAt - workspace:GetServerTimeNow()`. While it runs: "Quake" of 0.15 every 3 s made locally, and dust falling around the camera (one ParticleEmitter on an invisible part that follows the camera, 8 a second).

## Style
Panel (16,14,18) with transparency 0.2, corner 8, thin stroke (92,74,50), text (232,220,196), dim text (148,138,122), body font Montserrat (Font.fromEnum(Enum.Font.Montserrat)), headings Font.fromEnum(Enum.Font.Fondamento).
ScreenGui: ResetOnSpawn false, ScreenInsets CoreUISafeInsets, DisplayOrder 6. It must fit a phone of 666 x 374: nothing covers the middle or the lower half of the screen.
Folder for parts: `workspace.CryptView` (made by this script). Parts: Anchored, CanCollide, CanQuery and CanTouch false, CastShadow false, Neon or ForceField material, removed after use. Floor marks lie 0.12 above `At.Y`. A Cylinder part's round axis is X, so flat discs are rotated 90 degrees around Z.
Sector: up to 10 thin wedge shaped boxes fanned out, or triangles made of WedgeParts; it must look like one shape.
One RunService.PreRender connection for everything that moves. No `require`. Tabs. Short comments in plain English.
