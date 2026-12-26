# Task AG-06: children on the Map

Owner: Antigravity. File: `src/StarterPlayer/StarterPlayerScripts/Map.client.luau` (your own script, current source below).

Reply with ONLY the complete new Luau source, in one ```lua code block. No explanation, no placeholders, no TODOs. Use no tools, run no commands, create no files. Keep everything that is not named here exactly as it is.

Changes:
1. Remove the squire: the RunState attribute `Squire`, the "?" on the shrine and `isShrine`.
2. Add the four lost children. `Config.Children` (ReplicatedStorage.Config, you may now require it) is a list of 4 with `Name` and `Color`. RunState attributes `Child1` to `Child4` (string): "Hidden", "Lost", "Key", "Free", "Carried", "Safe". `Child1X`, `Child1Z` ... `Child4X`, `Child4Z` (numbers, may be nil): current position.
   - Draw a marker in the child's colour for "Lost", "Key" and "Free": a dot with a white 1.5 px stroke. On the large map also the name, and under it "locked", "key found" or "waiting". On the small map show the marker inside the range, and stick it to the edge outside the range (smaller, half transparent).
   - "Carried": small dot without a label. "Hidden" and "Safe": nothing.
   - Create the markers once, reuse them.
3. Teammates and the own arrow stay above the child markers.
