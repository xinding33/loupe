# Loupe

A macOS overlay that tells you which Genshin Impact artifacts to keep, level or feed, while you play. It's tested with the game streamed through GeForce NOW.

Loupe reads the game window you share with it, recognizes four- and five-star English artifact cards, and gives each one a verdict: **Keep**, **Level to +N**, **Review** or **Fodder**, with the character it's for and one reason. It works out every possible +20 outcome, how rare the piece is among new drops, and how it compares with your saved +20 artifacts. The reader never clicks in the game, upgrades or salvages anything. Three features do send input, only when you start them and only while the game is in front: [Scan Inventory](#scan-your-inventory) clicks through the Inventory grid to save the pieces you already have, [Select Strongbox Fodder](#strongbox) ticks the +0 pieces it calls Fodder for the Artifact Strongbox, and [auto-press](#auto-press) repeats one key, for skipping dialogue.

Loupe is a fan-made tool. It isn't affiliated with or endorsed by HoYoverse or NVIDIA.

## Install

```sh
brew install --cask xinding33/tap/loupe
```

Or download `Loupe-x.y.z.zip` from the [latest release](https://github.com/xinding33/loupe/releases/latest), unzip it and move `Loupe.app` to Applications. It needs macOS 14 or later; live capture and automatic monitor placement need macOS 15.2 or later. On macOS 14, enter card text by hand.

Loupe asks for no permission to read the game: you pick the window in the macOS sharing picker each session. Auto-press needs Accessibility access, and asks the first time you turn it on.

### Updating

Loupe checks for a new release once a day and installs it. Turn that off with **Install Updates Automatically** in the app menu, or use **Check for Updates…**. `brew upgrade` leaves it alone, because it updates itself.

Artifact Lens, Loupe's earlier name, kept its data elsewhere. On first launch Loupe moves the saved inventory and diagnostics from `~/Library/Application Support/ArtifactLens/` and imports its settings.

## Run

1. Click **Choose game window**. If the game runs locally under Wine, through Yaagl for example, first set **Display Mode** in the game's Graphics settings to a windowed size smaller than the screen. A window that fills the screen is treated as full screen and minimizes as soon as the picker takes focus, so it can't be selected.
2. Select the game window in the macOS sharing picker. With GeForce NOW it's **Genshin Impact on GeForce NOW**.
3. Select one five-star artifact in Inventory or on a character's Artifacts screen.
4. Wait for **Live card verified across two frames**.

The overlay shows only while the game, or the app streaming it, is in front; switch to Loupe or anything else and it hides. It starts compact near the top-right of the shared window's display. It follows that window between monitors. Drag the control strip to adjust its position; its reset arrow restores the corner. The strip also has expand/collapse, **Report**, and disable controls; hover for labels. The result surface passes clicks through to the game.

| Default shortcut | Action |
| --- | --- |
| Option + backtick | Expand or collapse the overlay |
| Option + Shift + backtick | Enable or disable the reader |
| Option + Shift + S | Save a snapshot of the game window and copy it |
| Option + Shift + R | Start or stop recording the game window |

Edit the shortcuts in the main window and click **Apply shortcuts**. Keys use US keyboard positions. Registration conflicts appear there; the menus and main-window controls remain available.

The viewfinder icon in the menu bar has the same controls without the main window: **Choose Game Window…**, **Reader Enabled**, **Overlay Expanded**, **Reset Overlay Placement**, **Save Snapshot**, **Record Game Window** and **Report Issue…**. It shows a dot while auto-press is on, and dims while both the reader and auto-press are off. The **Controls** menu has the same items except **Report Issue…**, which is in the Help menu. The menu bar is hidden while the game is full screen, so use the shortcuts there.

**Collapsed** still reads artifacts. **Disabled** hides the overlay, stops capture and new OCR, cancels evaluation, and clears live results. Inventory and settings remain. An in-flight read may finish, but cannot publish results or save artifacts. If macOS cannot stop sharing, the app reports the error and keeps OCR disabled.

Enable again to reuse the selected window if sharing permission remains valid. Otherwise choose the window again. Read a fresh Inventory card before entering Enhance. Disabling also stops collection and clears an upgrade link; re-enable collection or relink explicitly when needed. Expanding alone never enables capture. Reopen the main window from the Dock or the menu bar icon's **Show Loupe**.

## Auto-press

Auto-press repeatedly presses a key while a chosen app is in front. Sending inputs to an online game may break its terms of service; use it at your own risk. It comes from [Mash](https://github.com/xinding33/mash) and starts with **F** in **NVIDIA GeForce NOW**, several times a second, which talks, picks up items and skips dialogue in Genshin Impact.

1. Turn on **Press F repeatedly** under Auto-press in the main window, or press the toggle (`` ` `` to start with) while the chosen app is in front. A banner shows **Auto-press on** or **Auto-press off**, since the menu bar is hidden in full screen.
2. It presses only while the chosen app is in front. Switch away and it pauses; come back and it carries on.
3. It turns itself off after 10 minutes unless you change that.

The Auto-press panel sets the key, the toggle (a key, a key combination or an extra mouse button), the app, presses per second and the timer. **Choose…** next to the app lists GeForce NOW, the apps running now, and **Other App…** for one that isn't running. A game with no app bundle, one running under Wine for example, can be picked from that list while it's running if macOS shows it as a regular app. Under Yaagl it's usually listed as **wine**. It has to be picked again each time the game starts. The **Controls** menu has **Auto-Press On**.

Auto-press needs **Accessibility** access to press keys and to use a mouse button as its toggle. It asks the first time you turn it on; until then the panel shows **Open Accessibility settings** and auto-press stays off. It notices the grant without a restart.

Key presses are `CGEvent`s posted only while the chosen app is frontmost, checked with Accessibility just before each press. They run on their own thread, so a busy window doesn't delay them. If that check can't get an answer, nothing is pressed and a banner says so. A keyboard toggle is a Carbon hot key registered only while that app is in front, so it never takes the key from other apps. A mouse-button toggle is an event tap. Both swallow the toggle, so the game never sees it. The toggle can't be the key being pressed or one of the overlay's shortcuts. Auto-press works whether or not the reader is enabled. Don't run Mash at the same time: both would answer the same toggle.

## Wish history

**File > Export Wish History…** saves your wish history as a [UIGF v4](https://uigf.org) file, which wish trackers such as Paimon.moe and Stardb import. It works with the game running on this Mac, for example under Yaagl.

1. In the game, open **Wish**, then **History**, and let it load. That saves a link to your history, valid for about a day, in the game's web cache.
2. Choose **Export Wish History…** and where to save the file.

Loupe finds the game folder from Yaagl's settings. Otherwise it asks once for the folder with `GenshinImpact_Data` in it. If more than one copy of the game is found, it uses the one whose cache was written most recently. It downloads the history from HoYoverse with that link, banner by banner, which takes about 20 seconds the first time; the link goes only to HoYoverse's servers and isn't saved.

HoYoverse returns only your recent pulls, not your whole history, so Loupe keeps every pull it has downloaded in `~/Library/Application Support/Loupe/wishes.json` and adds new ones on each export. Each export has them all. Export every few months to keep the history complete. If that file can't be read, the export stops and leaves it alone. The game doesn't give item IDs, so `item_id` is empty; a tracker that requires it won't import the file.

## Scan your inventory

Verdicts compare new pieces with the ones you've levelled, so save those first. **Scan Inventory** does it for you: it clicks each levelled tile in the game's Inventory, from the top, reads its card and saves the four- and five-star pieces.

1. Choose the game window and open **Inventory**, then **Artifacts**. Sort by level, highest first, with no filter, and scroll the list to the top. Leave an artifact selected.
2. Under **Scan inventory** in the main window, click **Scan Inventory**. The Controls menu and the menu bar icon have it too.
3. Switch to the game. The scan starts once the game has been in front for a second.
4. Keep your hands off the mouse and keyboard. Any key, click, scroll or mouse move stops the scan, and so does the game leaving the front. What it read up to then is still saved.

**Include +0 pieces** keeps going past the levelled pieces to the end of the list, saving the +0 four- and five-star pieces too, so [Genshin Optimizer](#genshin-optimizer) can suggest which to level. A full bag takes a while. Loupe remembers the choice. A +0 card whose tile label reads a higher level is left unread, since the same lines can add up at either level.

It never measures how far a scroll went. It turns the wheel a little each way to learn which way is down, and stops if the list wasn't at the top. It reads every row on the first screen, then scrolls down about two rows less than a screen. On each new screen it clicks three tiles of the first row shown whole and finds that row among the rows it has read, near where the scroll should have brought it, by their cards, so it knows exactly where it is; more tiles, up to the whole row checked against every row read, only when three don't settle it. It then reads only the rows below that it hasn't. A scroll that went past everything read is taken back until a row it knows shows, and the next scroll is shorter. The game loads a long list in pieces, so a scroll that doesn't move the list is tried again after two, four and six seconds. It stops at the first +0 piece, unless **Include +0 pieces** is on, which is why the list must be sorted by level, or at the end of the list: a vacant tile, or a list that still won't move. A row with vacant tiles is the end only where the list fills it from the left, another tile in it shows a card, and no full row shows below it; otherwise it's left for the next screen. Even then it's the end only once a scroll down doesn't move the list, since tiles misjudged vacant in the lowest row shown would look the same. Rows are read only between the bar above the grid and the bar under it, whose pale buttons could otherwise pass for a row. When no vacant tile shows the end, the summary says so; scan again if more pieces follow.

After each click it waits only for the card to change and hold still, then clicks on while the card is read in the background. A card's level tag that's too small to read in the whole window is read again from the card alone, and a card that doesn't add up at the level read is tried at the level under its tile. One- to three-star pieces are clicked and passed over, since Loupe grades only four- and five-star ones. Rows are found from the pale strips their level labels sit on, so rows of one-digit labels, which are hard to read, are still found. The overlay hides while it runs, and **Collect cards as I browse** turns off until you turn it on again or relaunch, so the piece the scan stops on isn't saved after it. It needs **Accessibility** access to click, as auto-press does, and asks for it the first time. Each scan's steps are saved to `Last scan.log` beside the inventory, and small grayscale pictures of the grid at each scroll to `Last scan pictures`, for working out why one stopped early; neither holds the UID.

It clicks and scrolls only on the shared game window, only while that window is in front and still shared in the same session, and only where no other window, the game's included, covers it. It clicks only rows shown whole, below the bar above the grid. It never opens Enhance, locks, upgrades or salvages anything.

Each tile is one piece, so the scan counts copies: two identical cards in different tiles are saved twice, and a scan run again saves nothing new. A tile whose card doesn't change when clicked, because it's an identical copy of the last, the tile was already selected, or the click didn't land, is clicked again after a tile with another card, and after one with a third if need be. A tile that still shows no new card is counted as unread. Cards match saved records whatever their roll rule, so a GOOD import isn't saved again. A piece you levelled since it was saved replaces its old record, keeping its roll rule, when exactly one saved record could have become it and the scan covered that record's level without finding it. Covered means every level down to +1, or, for a scan stopped early, the levels above the lowest one it read, less the levels an unread tile could have: those between the pieces either side of it, or any below the last piece when it's the last. The end of the list covers every level only where a vacant tile shows it. **Last scan** under Saved inventory then lists:

- new pieces with more than one saved record they could have come from, or one at a level the scan didn't cover, such as +0 when it doesn't include +0 pieces, so that record may still be in the game. Each was added; remove the old record if it's gone.
- saved pieces, at a level and of a set the scan covered, that it didn't find in the game, likely salvaged or fed. **Remove these** removes them. Nothing is removed until you choose that.

**Undo** reverses a whole scan. A tile whose card couldn't be read is counted in the summary; select it by hand with collection on. A listed record that changes after the scan, by an upgrade saved to it, drops out of the list.

### By hand

1. Sort Inventory by level, highest first.
2. Leave **Collect cards as I browse** on. It starts on, and Loupe remembers whether you turned it off.
3. Select each +20 artifact, including equipped pieces, and wait for verification.
4. Check the saved count and recognized stats.
5. Turn collection off before evaluating new pieces.

Alternatively, use **Import** under Saved inventory for GOOD JSON or a Loupe or Artifact Lens backup. Imports merge without deleting existing records. Repeated imports do not multiply identical records; duplicates within an imported inventory are preserved.

Screen scanning cannot distinguish two identical physical artifacts. Use **Save copy** for an additional real copy. This matters for top-two and top-three comparisons. Expand **Saved +20 coverage by slot and main stat** to find sparse comparison groups; counts do not establish that the scan is complete.

Before upgrading a candidate, save it and choose **Link upgrade** on its inventory record. Let the app verify its Inventory card, then open Enhance. Advice updates when the displayed rolls settle. Click **Update linked** to replace the saved version. If collection is enabled and a record is linked, verified upgrades update that record automatically. Unlink before switching to another candidate. Do not scan a changing inventory order as if it were an artifact identity.

**Paste / correct card text** provides a manual path when OCR cannot read the card. It stops capture so live frames cannot overwrite your correction.

## Genshin Optimizer

[Genshin Optimizer](https://frzyc.github.io/genshin-optimizer/) works out which artifacts each character should wear, from damage rather than rarity, and its **Upgrade Opt** tab ranks unlevelled five-star pieces by how likely levelling them is to improve a build. It reads GOOD files, and the scanners it lists mostly run on Windows, so Loupe can be the scanner.

1. [Scan your inventory](#scan-your-inventory) with **Include +0 pieces** on.
2. Choose **Export GOOD** under Saved inventory, or **File > Export for Genshin Optimizer…**.
3. In Genshin Optimizer, open **Settings**, choose **Upload** on a database, load the file, check the counts it shows, and choose **Update Database**.

The file has every saved four- and five-star piece, unequipped and unlocked, since Loupe reads neither. Add your characters and weapons in Genshin Optimizer, by hand or from your Enka showcase; they stay there across imports. To refresh, scan and export again and upload with **Detect Updates/Dupes** on, so pieces already there are matched rather than added twice. **Delete weapons/artifacts not in import** removes pieces you've salvaged, and leaves your weapons alone since the file has none, but it also removes any piece the file lacks: three-star pieces, tiles the scan couldn't read, and pieces you added in Genshin Optimizer. Turn it on only after a scan that reached the end of the list with nothing unread, or check the counts the upload shows first. Remove the stale records **Last scan** lists before exporting, or Genshin Optimizer gets both copies. A piece flagged as Elixir-crafted in Genshin Optimizer loses the flag when a refresh matches it, since Loupe doesn't record it.

## What to farm

The **Farming** window (**Window > Farming**, ⌘2, or **Open Farming** on the dashboard) says what to spend Resin on. It works from your saved +20 pieces, so [scan your inventory](#scan-your-inventory) first; unscanned pieces make slots look emptier than they are. The dashboard shows its first domain.

**By character** shows one character's build slot by slot: the piece it wears, that piece's grade, the main stats it wants, and how many domain runs it takes, on average, to drop an upgrade there. Above that is the set to farm, its domain, and the runs and days of natural Resin per upgrade for the whole build. Characters with more than one role have a role menu.

**Account** ranks domains for the characters you own, and lists the sets they wear from weakest to strongest: how many of their slots are ready, who uses the set, and runs per upgrade. A ready slot wears an A or better, or a piece valued for its main stat alone. A set is strong with 80% of its slots ready and weak under 40%.

**My characters…** is where you tick the characters you own, optionally. Loupe can't see your account, and the list stays on this Mac. Each character uses its first build as listed in the [archetype table](docs/archetypes.md), until you pick another. Star the ones you're building now and the account ranking counts them double; the runs it shows don't change. With no characters entered, the account counts every character once, which says more about domains in general than about your account. The list also decides verdicts: once you've entered characters, the overlay, the dashboard and [Select Strongbox Fodder](#strongbox) judge pieces only for them, each with the build you picked, and with none entered they judge for every build of every character.

How it counts:

- Each role wears its four-piece set: the first five-star one it lists. A four-star set such as Instructor is passed over, and so is a 2pc + 2pc mix, which has no one domain; where a build lists a mix first, the window says so.
- It wears the best saved +20 piece of that set in each slot, except one off-set slot, as a 4+1 build allows. It takes your best piece of another set where that piece beats the set's own the way an upgrade would, and, of those slots, where it's rarer among drops than the set's own by the widest margin.
- A drop is an upgrade when it's the set, in a slot and with a main stat the role uses, and it finishes at A or better (see [the grades](#what-the-numbers-mean)) and above what's worn there. Mains the role uses count as equal and are compared by substats. A main the role values only for itself, such as an EM sands for an EM support, beats any piece of another main whatever its substats, and one worn fills the slot.
- The chance is exact for top-level domain drops: half for the set, a fifth for the slot, the main-stat odds, and the share of drops finishing high enough. Runs and Resin use the same assumptions as the rarity line.
- A domain's rate adds up over characters' slots, so a drop two characters could use counts twice. Off-set drops aren't counted, since every domain drops them alike. Sets only bosses and strongboxes drop have no domain row and no run estimate.

## Strongbox

The Artifact Strongbox, **Mystic Offering** at a Crafting Bench, turns three five-star artifacts of any set into one random piece of a set you choose. **Select Strongbox Fodder** fills the offering for you: it ticks each unlocked +0 piece whose verdict is **Fodder** and locks the ones worth keeping. You check the offering and press **Mystic Offering** yourself.

1. Save your levelled pieces first, with [Scan Inventory](#scan-your-inventory): verdicts compare new pieces with your +20 ones. Without any, Loupe says so in its summary.
2. Open **Mystic Offering** and choose the set you want. Leave the sort on **Base EXP**, which lists unlocked pieces first, +0 before levelled, and scroll the list to the top.
3. Under **Strongbox** in the main window, click **Select Strongbox Fodder**. The Controls menu and the menu bar icon have it too. Switch to the game; it starts once the game has been in front for a second.
4. Keep your hands off the mouse and keyboard. Any key, click, scroll or mouse move stops it.

A click on a tile ticks the piece and shows its card. Loupe reads the card and gives it the same verdict the overlay would:

- **Fodder** stays ticked.
- **Level**, **Keep** and **Review** are locked with the card's lock button, which unticks them too, so nothing feeds them by mistake. The first lock in a while may bring up the game's **Hint** about locking; Loupe stops there. Tick **Don't show again**, confirm, and run again.
- A card it can't read, or doesn't judge, is unticked with the red **−** on its tile and left unlocked. That includes a card when the card panel looks as it did just before the click, since the click may not have changed it; so a piece right after an identical copy is left to you. The summary counts these; look at them yourself.

It stops at 39 ticked, the most one offering takes, at the first levelled piece, at the first locked piece it didn't lock itself (unless **Unlock locked Fodder** is on, below), or at the end of the list. Every click is checked against the count under the grid, "create N Artifact Strongbox(es) … k/3": a tick must add one, a lock or untick take one away. Anything else stops it, and so does a dialog over the game, which it looks for before every click. Another app coming to the front stops it for good, even if the game comes straight back. A click already pressed when you stop is still released, so one last tick can land. When it ends, however it ends, it waits two seconds for any click still in flight, reads the count once more and compares it with the pieces it judged Fodder. If more are ticked, the summary says how many to check before offering: pieces ticked before the run, by you, or by a click it couldn't settle, with the piece whose card the game shows named when that may be one.

With the offering already full it clicks nothing. Run it again on the same screen, after the Hint or a stop, and it starts from the top: a piece already ticked, by an earlier run or by you, is judged and locked if it's worth keeping, but otherwise left ticked and not counted as this run's, so the summary asks you to check it; a piece Loupe locked since launch is passed over. The game moves locked pieces to the end only when Mystic Offering is opened again.

It finds its place after a scroll as Scan Inventory does, by clicking tiles it has passed and matching their cards. A click on a ticked or locked tile changes nothing, and one that ticks a tile it shouldn't is undone at once. It never presses **Mystic Offering** or **Auto Add**, never unlocks unless you turn on **Unlock locked Fodder**, and never changes the sort or the set. It doesn't save the +0 cards it reads, and **Collect cards as I browse** turns off as after a scan. Its steps go to `Last strongbox.log` beside the inventory.

### Locked pieces

Tick **Unlock locked Fodder** in the Strongbox panel to have Loupe judge locked +0 pieces too. It's off until you turn it on, and Loupe remembers it. Leave the sort on **Base EXP**, which lists the locked pieces after all the unlocked ones, +0 first.

Once the unlocked +0 pieces end, Loupe scrolls past the unlocked levelled ones by the level labels under their tiles, clicking none, to the first +0 piece after them: the first locked one. From there it clicks each locked +0 piece to see its card. One whose verdict is **Fodder**, with both the card and the label under its tile reading +0, it unlocks with the card's lock button, checks the lock turned and the card didn't change, then ticks it and checks the count went up by one. Any other piece, a card it can't read, or a tile whose label didn't read, stays locked. It stops at the first locked levelled piece, at 39 ticked, or at the end of the list. A locked piece met among the unlocked ones, locked since Mystic Offering opened, is judged where it is.

It unlocks any locked piece it calls Fodder, whoever locked it, so the summary names every piece it unlocked. Check them before you press **Mystic Offering**; lock any you want to keep again. If it stops between an unlock and the tick, the summary names that piece too.

## What the numbers mean

**The verdict** comes first in the overlay and dashboard: **Keep**, **Level to +N**, **Review**, or **Fodder**, with one reason. It is advice only; nothing acts in the game.

Verdicts follow the best grade (below) among the piece's characters:

- **Level to +20** an unfinished S. **Level to +N**, the next checkpoint, for an A or B, so the grade is read again as rolls land. A piece whose main stat fills an empty saved slot for a character who can only use that main stat also levels a checkpoint at a time.
- **Keep** a finished S or A. Saved pieces never make a good piece Fodder: an S, or an A for a damage character, is kept as a spare even when enough saved pieces beat it, finished or not. A finished B is kept while it ranks among the saved +20 pieces of that slot and main stat that its characters can use.
- **Which saved pieces count.** A character whose build uses the piece's set compares it only with saved pieces of that set, since a four-piece build would wear one of those instead; a 2pc + 2pc build compares it with every set granting either bonus. A character using it as an off-piece compares it with every set. A 4+1 build's off-set piece is usually the goblet, so an off-set goblet counts like an alternative set, an off-set sands or circlet counts below on-set characters, and an off-set flower or plume counts only at S.
- **Fodder** for C and D, when no character uses the slot and main stat, or when enough saved pieces already beat a B's best outcome for every character. A C sands, goblet or circlet is rescued when some character's saved pool of its kind is thin: not empty, since that usually means an unscanned bag, but smaller than the number of pieces that character's group can use. An unfinished one then levels to the next checkpoint, unless only a support grades it C; a finished one goes to Review. Flowers and plumes are never rescued, since every one has the same main stat and a thin pool of them soon fills with better drops.
- **Review** a finished B with no saved +20 pieces to compare, a rescued finished C, and pieces without an ordinary forecast. Save your +20 pieces first (see above) so the verdicts can use them.

Supports, roles without both crit stats, mostly need their main stat, and a flower suits nearly every support. Their grade levels a flower or plume only at S. Their A or B levels a sands, goblet or circlet one checkpoint while few saved pieces of that main stat grade as well for them, so crit goblets saved for a damage dealer don't fill a healer's pool; after that, only S levels. A finished support A or B is kept while it ranks among the saved pieces.

The character behind the verdict leads the shortlist. Defaults and measurements are in the [grading approach](docs/grading-approach.md).

**Character uses** is the default assessment. It covers every playable character through shared [archetypes](docs/archetypes.md): twelve stat profiles such as HP crit damage or EM reaction support. Each character is assigned its current builds, one or two each: a build has an archetype, its own main stats where guides differ from the archetype's, and its sets, four-piece or 2pc + 2pc. Where a character has several builds, its grades and verdicts name the build. Characters in one archetype share a grade, so a role is only as specific as its archetype. 15 roles were also reviewed one by one: Alhaitham, Bennett, Fischl, Furina, Itto, Kazuha, Kokomi, Kuki Shinobu, Nahida, Neuvillette, Raiden Shogun (Hyperbloom), Sucrose, Xiangling, Xingqiu, and Yelan. They keep their reviewed details; other roles say they come from an archetype. Coverage includes unowned characters and off-pieces, until you enter the characters you own under [What to farm](#what-to-farm). See the [coverage and source limits](docs/character-coverage-expansion.md) for the reviewed roles.

The dashboard and overlay show the same shortlist of up to five potential users. The verdict's role comes first. The rest follow the verdict's own order: roles still open before roles set aside, then grade, then set fit, then the rarer result. Grades are rarity among drops, not damage. Set-aside roles are dimmed: **Covered** when enough saved pieces they would wear already beat this one, or an off-set flower or plume graded below S. The five show one role per character and different archetypes before repeating one, open roles first. Select a role in the dashboard to inspect its assumptions and forecast; your selection stays in the shortlist. **Show all N eligible roles** reveals the rest. A character with several builds shows its best-rated build for the piece, named beside the character; the selected character's other builds that fit are listed in its detail, one click away.

Experimental S/A/B/C/D grades say how worth rolling a piece is for each role. Each letter has an example start, taken at its lowest rolls with every other line useless, ranking the role's lines by weight:

| Grade | Example start | In an ATK crit build | Meaning |
| --- | --- | --- | --- |
| S | four lines, the four best | CRIT Rate, CRIT DMG, ATK%, ER | could be one of your best pieces |
| A | three lines with the two best | double crit | worth rolling |
| B | three lines with the best and third best | one crit and ATK% | level to +4 and look again |
| C | one line of the best stat | one crit | fodder |
| D | less | | fodder |

A piece earns a letter when its expected +20 score, which counts the rolls it already has, reaches the example's. A finished piece is graded by its score. A letter must also be no more common among a role's finished drops than in an ATK crit build: about 1% of finished pieces reach S, 20% A or better and 27% B or better. That second rule holds narrow builds, such as EM-only supports, to the same standard. Grades are exact for domain drops: main-stat odds, a 20% chance of four starting lines, substat appearance weights, and the four roll tiers. They are not damage, and they ignore what you already own.

Rolls are weighted by role. Damage roles count CRIT Rate and CRIT DMG fully, ATK%, EM or ER at 0.75 of a crit roll and HP% or DEF% at 0.85, because sands, goblets, sets and buffers already supply the scaling stat. Supports count their core stats fully. Secondary stats such as a damage dealer's ER count 0.25.

A piece is **Ungraded**, which does not mean bad, when no useful substat can appear on it (an EM-main piece for an EM-only role) or when there is no final score or forecast. Grade badges use gold S, purple A, blue B, green C, and gray D; a dashed badge means Ungraded. The outcome tiles show Median, P90 and best possible +20 scores with their rarity among new drops, and the chance of finishing A or better. The rarity line also gives the expected cost of farming a better piece of the same set, slot, and main stat, as days of natural resin (years past two years). It assumes top-level domain runs, about 1.07 five-stars per 20 resin, split between the domain's two sets. The dashboard adds the resin total, and its tooltip lists resin, runs and five-star drops. The compact overlay adds one account line that always names the comparison scope and saved count. See the [grading approach](docs/grading-approach.md) for the method.

Choose **Manual profile** for other characters or stat combinations. The manual score remains available independently of character assessment. Its **Compare with** choice applies only to the manual profile; each character role picks its own comparison, as above.

- **All sets (off-piece):** compare the same slot and main stat across every saved set.
- **Same set:** also require the same artifact set.
- **Now:** current weighted roll score.
- **Median +20 / P90 +20:** the first possible final score whose cumulative probability reaches 50% or 90%.
- **Best possible:** maximum final score, not a likely outcome. At +20, show the final score without redundant upgrade projections.
- **Best rank:** best reachable rank in that comparison pool. Ties share rank.
- **Top N or tied:** probability of reaching or exceeding the current Nth-best score.
- **Strictly beat #1:** probability of exceeding the best score, excluding ties.

Manual profiles cover crit, ATK, HP, DEF, EM, ER, and common combinations. Presets label **Valued stats**; custom settings label **Roll weights** from 0 to 100. One maximum-sized useful roll at weight 100 is one point. Equal CRIT Rate and CRIT DMG roll weights already account for their approximately 1:2 stat amounts. These weights are not character percentages or damage multipliers.

Character profiles use the fixed role weights above and list secondary stats separately. ER requirements and Crit caps need full-build context and are not resolved by the card. Grades describe intrinsic screening quality; stronger saved inventory does not lower a grade.

Percentiles describe the artifact's possible rolls, not its rank among other players. Discrete outcomes mean the probability of exceeding P90 need not be exactly 10%. Best possible is a ceiling, not a recommendation to spend resources on every nonzero chance.

The baseline always says **partial inventory**. Unscanned pieces can change every rank. Unfinished inventory pieces are not treated as +20 benchmarks. With no comparable +20 pieces, the app shows potential but withholds ranks and probabilities.

## Model and limits

Ordinary five-star upgrades only. The model activates a known fourth substat at +4 when necessary, then enumerates remaining stat/tier outcomes. It uses normalized 70/80/90/100% roll tiers and equal probabilities across four stats and four tiers. Displayed totals resolve to the nearest tenth of a maximum roll. The probabilities are exact for this normalized model, not exact damage or internal-stat comparisons.

Current five-star cards preview the fourth substat. If that line is missing, read or enter the stat and its value instead of guessing an unknown-stat distribution. The [starter-model reference](docs/starter-probabilities.md) records the evidence and activation tests. The +4 activation is fixed when the preview is known; later random rolls are separate.

Crafted artifacts with guaranteed rolls and Dust reshaping need a different probability model. Mark **Crafted / guaranteed rolls** before reading those cards. Visible special-rule text also disables ordinary odds, but the app cannot reliably infer provenance from every card. Unfinished GOOD imports are conservatively marked special because the import does not establish their roll rules. Their finished +20 stats can still serve as benchmarks.

The live reader targets one full artifact card, in Inventory or on a character's Artifacts screen, and the Enhance stat panel. Enhance omits set and rarity, so it requires a previously verified card in the same capture session. Item name, slot, main stat, substats, and upgrade-event count must agree. Enhance OCR reads separate title and stat-table crops at a fixed resolution. Language correction applies to the title only, not numbers.

Each Enhance field needs two matching observations within the last two seconds, using at most five frames. A missed field can use that recent evidence while other fields remain readable. A changed field blocks a new result until confirmed. A changed level resets the evidence, so the old inactive row cannot carry into an upgrade. Window-size changes and leaving Enhance also reset it. The parser removes decorative punctuation but does not infer digits or repair ambiguous decimals. Lower-confidence text can confirm an exact previously verified card, but cannot establish changed stats.

The reader looks at the shared window five times a second. A new frame is read at once while the reading is still changing, so a new card is usually verified about half a second after it appears. Once the reading settles, the screen is read at most twice a second.

A missed reading keeps the last verified result visible for up to three seconds, labeled **Rechecking**. Saving and automatic collection pause until two consecutive readings agree again. The timeout runs from the last verified reading, not the last received frame. A different parsed card immediately hides the old result. Capture stops clear it immediately. Return to Inventory if the reader loses context; ambiguous material previews do not produce new advice.

Enhance reading can still fail when particles overlap text. Rechecking changes a small status label rather than replacing the recommendation heading. The diagnostic recorder below captures failures for local regression testing.

A **Fodder** verdict covers the builds each character is assigned. A piece may still have set value or a use in a build no archetype describes.

**Four-star pieces** stop at +16, roll 80% as high, and are judged by set and main stat only, without odds or a grade. Guides still give Instructor and The Exile to some supports, such as Bennett, Kuki Shinobu in Quicken, Nahida and Zhongli (see [archetypes](docs/archetypes.md)). A four-star piece never counts toward a 2pc + 2pc option. A four-star piece of a set and main stat such a character uses levels to +16 and is kept until two like it are saved; after that, only one with more of the character's useful lines than a saved copy goes to Review. Every other four-star is Fodder. Rarity comes from counting the gold stars on the card.

## Data and privacy

Only the window selected in the sharing picker is captured. Vision OCR runs on this Mac. Loupe makes two kinds of network request. The daily update check asks GitHub for the latest release and sends nothing about you or your artifacts. [Exporting wish history](#wish-history), only when you choose it, sends the game's history link to HoYoverse's wish history API, the same request the game makes; the link isn't saved or logged. Diagnostic buffering is off at each launch. Without opt-in buffering or explicit recording, normal reading retains no diagnostic images. Recognized inventory records are plain JSON at:

```text
~/Library/Application Support/Loupe/inventory.json
```

Every copy of Loupe uses this one file: each release and a development build (`Loupe Dev`). From the version after 0.8.0, a record a copy can't read, written by a newer version for example, stays in the file unchanged and isn't shown, and fields a copy doesn't know stay on the records it saves. Only one copy can be open at a time: opening another offers to quit the one that's open. If the file changes while Loupe is open, because you put a backup back for example, Loupe loads it again before its next change. Writes are atomic. Before its first save after each launch, Loupe copies the file into `Inventory backups` beside it, named by the time in UTC and the version, and keeps the newest 10. **Undo** under Saved inventory reverses the last inventory change during the current session. A file that isn't an inventory at all disables saving rather than being replaced.

**Snapshot** saves the next frame of the shared window as a PNG and copies it, so you can paste it into an issue or a chat. **Record** saves the shared window twice a second as numbered PNG images until you stop it, for up to 240 frames (about two minutes); capture stopping also stops it. Both work from their shortcuts while the game is full screen, with a banner to confirm, and are under Diagnostics in the main window, in the Controls menu and in the menu bar icon's menu. Files go to `~/Library/Application Support/Loupe/Diagnostics/`, and the folder button under Diagnostics shows the last one in Finder. They may contain your UID or chat. They stay outside the repository and nothing uploads them; a copied snapshot goes wherever you paste it.

## Report a reading or overlay problem

1. Enable **Buffer diagnostic crops** in the main window.
2. Reproduce the problem while the reader is enabled.
3. Click **Report issue** in the main window or overlay strip, or choose **Report Issue…** from the menu bar icon or the Help menu.
4. Review the retained crops, metadata, and replay limitations.
5. Choose the issue type and optionally enter the expected reading and notes.
6. Click **Save local report...** and choose a new destination.
7. Share that folder with an agent only after checking its contents.

The buffer reuses existing OCR reads. It adds no capture or OCR loop and performs no continuous disk writes. While it's on, a frame is never answered from the last reading: every result comes from OCR, read at once while the reading is changing and at most twice a second once it settles. Its limits are ten seconds and 24 MiB of accounted evidence, including metadata. Large crops can shorten the retained history; the controls show actual sample count, duration, and image bytes. These limits are not a promise about total app memory or measured overhead.

Reporting freezes evidence before opening the preview and pauses collection. Closing the preview resumes opted-in collection only for an active capture session. Disabling the reader, changing sessions, or turning buffering off clears buffered images and unsaved previews. Already-authorized saves may finish; completed report folders are never automatically deleted.

Reports contain timestamps, OCR inputs and observations, parser decisions, displayed results, relevant comparison pieces, settings, and placement geometry. Expected readings are annotations and never change inventory. Crops and metadata can contain identifying text. Nothing is uploaded automatically, and other monitors and audio are not recorded.

Enhance reports retain exact prepared Vision inputs for replay. Inventory reports are partial: the current reader searches the full window, but the buffer keeps only the selected card crop or metadata. It cannot replay the full-window search or star detection. Initial confirmation history and verified Inventory context can also precede the retained sequence. Use **Record** when a full-window reproduction is needed.

A saved folder contains `manifest.json` and raw `.rgba` inputs. The [diagnostic integration reference](docs/diagnostics-design.md) describes the format. The preview displays all retained images before saving; no separate image viewer is required to review them. Reports include the packaged source fingerprint and the active character/calibration versions.

Agents can use the [local replay command](docs/diagnostic-replay.md) to rerun Vision and parsing without launching the desktop app or reading its inventory. Replay compares parsed artifact identities; free-text corrections remain annotations for review.

## Build

Building needs Xcode with a Swift 6 toolchain. No external packages, accounts or API keys.

```sh
make check   # strict swift-format lint, then every test
make app     # dist/Loupe Dev.app
open "dist/Loupe Dev.app"
```

`make app` runs `scripts/build.sh`, which signs with this Mac's Developer ID certificate if it has one, so the Accessibility grant that auto-press needs survives rebuilds. Otherwise it signs ad hoc, and macOS asks again after each build. Set `SIGN_IDENTITY` to choose another identity. Builds from source never update themselves. `make format` fixes formatting.

### Release

Push a `v` tag, e.g. `git tag v0.1.0 && git push origin v0.1.0`. The release workflow tests, signs, notarizes and publishes `Loupe-0.1.0.zip`, then updates the cask in [xinding33/homebrew-tap](https://github.com/xinding33/homebrew-tap). To make a release on this Mac instead, run `scripts/release.sh`.

## Development

See [project status](docs/status.md) for what is verified and what remains open.

- `LoupeCore`: auto-press settings and timer, validated artifact data, card parsing, per-field OCR confirmation, probability distributions, and inventory persistence.
- `Loupe`: ScreenCaptureKit, Vision OCR, key posting and global shortcuts, native windows, and user workflows.
- `LoupeCoreTests`: roll events, ties, ranking scope, invalid input, imports, duplicates, upgrade identity, persistence, and live-reading stability.
- `LoupeTests`: synthetic Enhance images passed through Vision and the card parser at two resolutions, plus an opt-in recorded-sequence test. These tests need access to macOS Vision services and may not run inside a restricted process sandbox.

For a recorded Enhance sequence, put its expected Inventory card text in `expected.txt` alongside the PNG files. Set `LOUPE_FIXTURES` to that folder when running `make check`. The replay test checks card identity, requires at least 95% readable frames, and rejects any clearing of the result after initial verification. It is skipped without that environment variable. Synthetic tests alone do not establish live-reader reliability.

The core does not capture screens or depend on the UI. OCR waits for two consistent readings before enabling advice or collection.

## Research references

- [KQM artifact guide](https://keqingmains.com/misc/artifacts/): upgrade checkpoints, roll tiers, stat rounding, and the limits of crit-only evaluation.
- [Genshin Optimizer](https://github.com/frzyc/genshin-optimizer): inventory interchange through GOOD and existing artifact optimization work.
- [Apple ScreenCaptureKit](https://developer.apple.com/documentation/screencapturekit/capturing-screen-content-in-macos): selected-window capture.
- [Apple Vision text recognition](https://developer.apple.com/documentation/vision/recognizing-text-in-images): on-device OCR.
- [Apple fullscreen auxiliary windows](https://developer.apple.com/documentation/appkit/nswindow/collectionbehavior-swift.struct/fullscreenauxiliary): fullscreen overlay window behavior.

## AI disclosure

Loupe's implementation, tests, and documentation were developed with AI assistance.

## License

Copyright 2026 Xin Ding. Licensed under the [Apache License, Version 2.0](LICENSE).

Genshin Impact is a trademark of HoYoverse. Game data such as stat values and drop odds comes from community research, credited above.
