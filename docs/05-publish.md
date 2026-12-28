# Publish Grimwatch on Roblox

**Public since 2026-12-26** for age-checked players of 16 and over, version 0.20.0 (2026-12-27) with the paid "Rise again", 50 players per server. A run never has more than 5: a wagon has five seats and its server is private.
Rated **Mild** since 2026-12-26 (`docs/06-content-answers.md`). The poster and three action pictures are on the page since 2026-12-27. Still to do: the last steps for players under 16 (ID check, 2-step login, fee, 100 players).

Rules checked on 2026-12-26 in the Roblox Creator docs. All models and textures belong to
the account that made them. **Publish from that same account**, or players will not see the models.

## Texts to paste
All texts below are on the Roblox page since 2026-12-27.

**Name**

Grimwatch

**Promotional text** (25 characters at most)

Endless nights. One fire.

**Genre**: Survival

**Description**

> How many nights can you last? 🔥
> A crowned shadow walks in the dark. Feed the Beacon, push back the night and hold your keep, alone or with up to 4 friends.
>
> ⚔️ CRAFT & BUILD
> • Chop wood, mine ore, smelt copper, iron and gold
> • Make swords, crossbows, blunderbusses and armour you can see on your hero
> • Raise walls, traps, archers, a ballista and your own house
>
> 🐺 FIGHT & RESCUE
> • Face wolves, bears, goblins, orcs and the Hollow King
> • Every 12 nights: RAID NIGHT!
> • Find 4 lost children and carry them home
> • Friend down? Get them back up with a bandage or medkit
>
> 🏆 There is no last night. Climb the boards for nights, kills and gold.
>
> 📱 Phone, tablet and computer. Early version: tell us what to add next!

The text can be changed without the website: open the published place in Studio, then `PATCH /cloud/v2/universes/{universe}/places/{place}?updateMask=description` with the Studio tool for Open Cloud. With the local file open it is refused.

## Pictures (in `docs/store`)
- Icon: `icon.png`, the Red Alpha and a hero under the blood moon, with the words "Best survival game". Uploaded on 2026-12-28
- Pictures, in this order: `action-1-raid-night.jpg`, `action-2-feed-the-fire.jpg`, `action-3-save-your-friends.jpg`
- The same three are active under **Thumbnails > Home Page**, for the lists of Roblox. Roblox takes turns showing them.
- `old/`: the first icon and pictures, taken off the Roblox page on 2026-12-27, and the Hollow King icon (`icon-hollow-king.png`), replaced on 2026-12-28
- `badges/`: the pictures of the four badges, uploaded on 2026-12-27 (`all-four.png` shows them together)
- `mockups/`: the two posters that were not chosen

## Steps
1. Open `Grimwatch.rbxlx` in Studio, then **File > Publish**. Turn Team Create off, so the file can overwrite the game later. Fill in the texts,
   icon and first picture. **Save**. (Done on 2026-12-26.)
   **Set the server size to 50** on the Creator Dashboard: the game, **Places**, the place, **Access**. Roblox does not take it from the file. (5 until v0.10.0, 50 since the lobby.)
2. Join it yourself once from the Roblox app, on a phone if you can. Only you can see it now.
3. **File > Publish** again, then **Continue**. Roblox asks two questions about content for 16+ and for 18+. Answer them yourself.
   What the game has: cartoon fights with axes and swords against wolves, bears and armoured raiders. No gore, alcohol, gambling, romance or
   bad language. No blood from v0.9.2 on. All answers: `docs/06-content-answers.md`. One thing is for sale: "Rise again", 99 Robux (`docs/04-status.md`).
4. Press **Publish**. Roblox may ask for an age check first.
   When there are new models, Studio asks to **Grant Permissions and Publish**. That permission is permanent, so the owner says yes to it each time.
5. On the Creator Dashboard, open the game: **Configurations > Places > Thumbnails > Experience Detail Page** for the other pictures. (Done.)
   A new picture goes live at once, on top of the list. Drag the list into order, then **Save Changes**.
   Texts: **Publish settings > Game details**. Icon: **Configurations > Places > Icon**.

## Who can play
| | Who | What it needs |
|---|---|---|
| First | Age-checked players of 16 and over, and your trusted friends | An account at least 2 days old, an age check, the two questions |
| Later | Everybody, children too | ID check (18 and over), 2-step login, the whole questionnaire (done), a paid Roblox Plus or Premium for 2 months **or** 1,000 Robux (refundable), and 100 plays by very active players of 16 and over within 60 days |

The Creator Dashboard only opens for the account that owns the game, the same one as in Studio.

## After a new version
Open the new `Grimwatch.rbxlx`, **File > Publish As**, pick Grimwatch and overwrite the same place. Then restart the servers from the Creator Dashboard. New servers use the new version by
themselves, a running one keeps the old version until it empties. Click the File menu once and wait for it: it opens late.
