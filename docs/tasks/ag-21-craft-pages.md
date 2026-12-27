# Task for Antigravity: pages in the craft table (`CraftTable.client.luau`)

Below is the current LocalScript of the craft table in a medieval survival game on Roblox. On a small phone it shows one and a half of about 80 recipes at a time, in one long list. Change it. Reply with the WHOLE new script in one ```luau block, no explanations. Do not use any tools, do not read or write files.

## What to change
1. **A row of page buttons** under the header, always visible, does not scroll: `Now`, `Tools`, `Base`, `Defence`, `Armour`. Names after the first from `Config.CraftPages`. A recipe is on the page `Config.PageOf[recipe.Id] or "Tools"`. Five equal buttons over the full width, height 32, gap 6, text size 14 GothamMedium. The chosen one: ember background with dark text. The others: card colour, with the number of things you can make right now in brackets when it is more than 0, for example "Tools (3)".
2. **Page `Now`** is chosen every time the table is opened. It holds:
   - every recipe of all pages that can be made right now (level reached, not built up to Max, enough material), in Config order;
   - the upgrade card: FIRST when it can be paid, otherwise after them;
   - then a small heading "Almost there" and the 4 unlocked, not finished recipes that miss the fewest pieces in total (the sum of need - have over all costs; ties in Config order). They have the normal grey Craft button.
   - If nothing can be made: a line of text at the top "Bring logs, pelts and iron to make things here".
3. **The other pages**: the unlocked recipes that can be made, then the unlocked ones that miss material, then the finished ones ("Built"). Below them, per higher level, a heading "At table level III" and ONE short card per locked recipe: only the picture (32 px instead of 48), the name and the info text in one line (truncate at the end). No costs, no button, no "Locked" badge. The upgrade card is not on these pages.
4. Changing the page scrolls to the top. A refresh on the same page (the stockpile changes) keeps the scroll position, as now.
5. Smallest text size is 13 everywhere (now 12). `Costs` texts 14.
6. The stockpile line stays, but on a phone (`viewportSize.Y < 500`) hide it, move the page buttons up and use the room for the list.
7. On gamepad, L1 and R1 turn the pages while the table is open: use `UserInputService.InputBegan` with `Enum.KeyCode.ButtonL1/ButtonR1`.

Keep everything else as it is: all remotes, prompts, closing rules, colours, the icon cache (icons are created once and moved, one icon per recipe id; an icon can be only in one card at a time, so never show a recipe twice on a page), generation check, attribute listeners. Keep the first comment line and the style of the code. No image assets, no new modules, no deprecated APIs.

## The script now
