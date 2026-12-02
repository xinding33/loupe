# Strongbox fodder: plan

Date: 2026-11-28
Status: built 2026-11-28, checked against the recordings below, not yet run live.

The Artifact Strongbox (Mystic Offering, at a Crafting Bench) takes three five-star artifacts of
any set and gives one random five-star piece of a set you choose. Ticking dozens of +0 pieces by
hand, and checking each card, is slow. Loupe already gives every card a verdict, so it can do the
ticking: it ticks the +0 pieces it calls Fodder and locks the rest, and you press **Mystic
Offering** yourself.

## What the screen does

From a 123-frame recording of the Mystic Offering screen on 2026-11-28 (GeForce NOW, 2560x1664):

- The grid lists five-star artifacts only, with a level label (`+0`) under each tile, as in
  Inventory. Equipped pieces aren't listed. Locked ones are, with a small lock badge at a tile's
  top left.
- The default sort, **Base EXP**, lists unlocked pieces first, +0 before levelled, then locked
  pieces. Level, Quality and each stat are the other sorts, and a button reverses the order.
- One click on an unlocked tile ticks it: green border, a green check at the top right and a red
  **−** at the top left. The piece's full card pops up over the right panel, laid out as in
  Inventory.
- A click on a ticked tile only shows its card again. Only the red **−** unticks it, and the card
  fades away after it.
- Locking a ticked piece from its card unticks it as well, and the card stays up with a red lock.
- A click on a locked tile ticks nothing. It shows the card, with a red lock, and a toast, "This
  equipment is locked. It must be unlocked in order to be used as material.", that covers the
  first substats for a moment.
- The card's lock button locks or unlocks the piece. The first lock opens a **Hint** dialog
  ("This equipment has been locked…", with **Don't show again** and **Confirm**). Locking or
  unlocking didn't reorder the grid.
- Two counters show the selection, and Vision read both on every frame: under the grid, "You can
  consume the currently selected materials to create **N** Artifact Strongbox(es) (Amount
  required to obtain next Strongbox: **k/3**)", and on the right panel **total/slots**
  (`10/12`). Vision reads a lone `0` as `O` or `l` at times.
- One offering takes up to 39 pieces. At 39/39 a click on another tile shows "Maximum amount
  reached" and Auto Add greys out.

Three more recordings the same night showed the red **−**, a lock on a ticked piece and the cap.

## What Loupe does

1. You open Mystic Offering, choose the set, leave the sort on **Base EXP** with the list at the
   top, and click **Select Strongbox Fodder** (main window, Controls menu, menu bar icon). It
   starts once the game has been in front for a second, as Scan Inventory does.
2. It reads the grid and works only on unlocked +0 tiles. A tile labelled above +0 ends the
   list without a click. A locked tile is found by a click that ticks nothing and a card with a
   red lock, which changes nothing, and ends it too, as does a vacant tile.
3. For each tile it clicks once, waits for the counter and the card, and reads the card:
   - **Fodder** (a verified five-star card): stays ticked.
   - **Level, Keep or Review**: locked with the card's lock button, which unticks it too, so the
     next run skips it and nothing feeds it by mistake.
   - **Unread**: unticked with the red **−**, not locked, and listed in the summary.
4. Every click is checked against the counter: a tick adds one, and a lock or an untick takes one
   away. Anything else, or a dialog, stops the run.
5. It stops at 39 ticked, at the end of the unlocked +0 pieces, on any key, click, scroll or
   mouse move from you, or when the game leaves the front. A leftover one or two past a multiple
   of three stay ticked.
6. The summary: "Ticked 33 Fodder pieces (11 Strongboxes). Locked 4 to level, 2 to review.
   1 unread, left unticked." It warns when no +20 five-stars are saved, since verdicts compare
   with them. However it ends, it then reads the count once more and says how many ticked
   pieces it didn't judge Fodder, to check before offering.

Once a tile is done it is ticked, locked or, rarely, unticked and unread. Clicking a ticked or
locked tile again only shows its card. That lets the run find its place after a scroll by
clicking tiles and matching cards, as Scan Inventory does (`InventoryStitchGame.look`); a click
that does tick a tile, an unread one or one not reached yet, is undone with its red **−** at
once. A locked tile's toast is waited out before its card is read.

It never presses **Mystic Offering** or **Auto Add**, never unlocks, never changes the sort or
the set, and never answers a dialog. It doesn't save the +0 cards it reads. The overlay hides
while it runs, and its steps go to `Last strongbox.log` beside the inventory.

## Code

- `LoupeCore` (`Strongbox.swift`): reading the count, the decision for each card, the 39 cap
  and the summary. `InventoryStitch` gained a boundary card, a tile it doesn't take, and `look`
  for the clicks that find its place. All tested.
- `Loupe` (`StrongboxScan.swift`): `InventoryScanner` runs either job, so the grid walk and the
  input checks are shared and only one runs at a time. New: the per-tile tick, lock and untick
  with their checks, finding the red **−** on a ticked tile and the lock button on the card,
  and recognizing the toast and the Hint dialog. Each was checked on the recorded frames: the
  count, locked and unlocked buttons, no card, the red − on exactly the ticked tiles, the toast
  and the Hint.
- CLAUDE.md: the input invariant names Strongbox selection, and what it may do: tick, untick,
  lock keepers and scroll, on the shared window, only while nothing covers it.
- README: a Strongbox section.

The first live runs (2026-12-01) also showed:

- The list fades out from about y 0.117, so after a scroll the top row's red − can be cut off
  and a ticked tile read as unticked. The grid's top edge is now the sort bar's text + 0.04
  (0.126), and a row counts as whole only below it.
- The card pops up level with the tile clicked, over the panel's "…through Offerings" (x 0.767).
  A set line level with that text and long enough to end near it, as "Scroll of the Hero of
  Cinder City:" does, was read as one line with it, so the card couldn't be read. Once the
  slot line is found, the card is read again from the window cut off 0.365 window heights right
  of it, so nothing beside the card is left to join a card line.

The first lock may open the Hint dialog. The run stops there; tick **Don't show again**, confirm
it, and run again. The first live run (2026-12-01) showed the lock waits on the Hint: the count
held and the piece stayed ticked with the Hint up. So Loupe remembers a piece from its lock
click on, and the rerun passes over it once it shows locked.
