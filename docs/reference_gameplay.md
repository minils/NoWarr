# What makes the reference game work

On 2026-12-30 the owner asked for the browser game "Top War" to be played by a bot and its gameplay to be extracted. This is the result: five stretches of its runner mini game, played with a guest account, read from positions, labels and screenshots. **Take the ideas, not the look, names, numbers or level layouts** (see the rules in `AGENTS.md`).

Limits: one to three runs per stretch by a simple bot. Figures were counted by helmet colour in pictures, so dense groups are undercounted. Later stretches may differ.

## What happens
A squad at the bottom, a road 7 units wide, everything comes closer at 3 units per second. It starts with one soldier and lasts 37 to 50 seconds.

| Stretch | Idea | Result (1 by hand, the others by the bot) |
|---|---|---|
| 1 | Introduction: a gate, barrels, few enemies | won, even without steering |
| 2 | Gates decide everything, boss at the end | lost, then won |
| 3 | Rows of enemies, burning tyre stacks, a hero as a reward, boss | lost, then won |
| 4 | **Fork:** the squad stands still, see below | won |
| 5 | Starts with a hero, targets of 90 to 360 hits, tanks and helicopters | lost |

**Gates count every hit.** A gate starts at -7, each bullet adds one, and what it shows when the squad walks through is what the squad gains. More soldiers fire more bullets, so the next gate gives far more. In stretch 2 the gates paid 6, 24, 89 and 251. This is a snowball the player can see, and it has no upper limit.

**Barrels show what is inside.** The soldiers or the weapon stand on top, the number is the hits left. A barrel that is still closed when it arrives crushes part of the squad, so every target is a bet: do I get it open in time?

**The fork is the long target the owner misses in NoWarr.** On the right an endless queue of bottles, each with one soldier: as long as you fire there, the squad grows. On the left the stream of enemies, with better and better weapons in between (2, 4, 9, 27, 69, 97 hits). You cannot do both, and the choice comes back every few seconds. When the stream is beaten, a giant bottle with a hero remains, a last target for the whole squad.

**Enemies run at the player at the end.** They march down their road in ranks. Once they are close, somewhere between a third of the screen and a few metres before the squad, they break ranks and run straight at it, one after another, whatever lane it is on. Nobody slips past. Heavy ones (soldiers with large guns, tanks, helicopters) stop at a distance, crowd together and shoot. Barrels stay on their lane and roll past. This was read from single frames of stretches 4 and 5; distances and speeds were not measured.

## Compared with NoWarr 0.8.0
Measured with the simulated average player (all ten levels) and with the logs of stretches 2 to 5.

| | Reference | NoWarr 0.8.0 |
|---|---|---|
| Targets in view, on average | 5 to 6, at the fork 17 | 0.6 to 2.1, mostly below 1 |
| Targets in view, at most | 8 to 10, at the fork 28 | 2 to 6 |
| A target is visible before it arrives | about 20 s | about 6 s |
| Enemies in view, on average | 16 to 24 | 94 to 199 |
| Chances for new warriors | a new row of targets every 3 to 7 s | longest wait between two gains 13 to 49 s |
| Upper limit of one target | none | fixed gift |

So it is not the number of enemies that makes the reference lively. There is always a choice, one sees it coming, and firing longer always pays more. NoWarr has the bigger crowds and too few decisions.

## What follows for NoWarr
The owner agreed to all five, and 0.9.0 is built from them. The enemies that run at the squad were their own addition.
1. **Always four to six targets in view**, in different lanes and visible for 15 seconds, so that the player plans ahead. Fewer enemies in return, about half.
2. **A target without an upper limit:** a summoning arch in which one more warrior appears with every few hits. Whoever stands in it when the squad arrives joins. Its state is shown by the figures themselves, no numbers needed.
3. **The fork as a rule of its own:** the squad holds a crossing, prisoners on one road, the stream with weapons on the other. A candidate for level 1 or 2, since it explains itself.
4. **A last great target** that asks for the whole squad, instead of simply reaching the end of the track.
5. Keep the length of the levels (the owner found 35 to 60 s much too short), but build them from several such snowballs.
