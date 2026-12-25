# Task AG-02: Review the server code

Owner: Antigravity (review only). Use no tools, run no commands, create no files.

Review the Luau server scripts below for real bugs. Look for: exploits through the `Action` remote or ProximityPrompts, players joining, leaving, dying or resetting at bad moments (every phase, including zero players left), state that survives into the next run, memory leaks, wrong Roblox API use, errors that would stop the main loop, and AI that gets stuck.

Rules:
- Report at most 10 findings, most serious first. Only report what you can point to in the code.
- For each: file and function, what goes wrong and how to trigger it, and the smallest fix as a short code snippet.
- Skip style, naming, and balance opinions.
- If you are not sure about something, say so.
