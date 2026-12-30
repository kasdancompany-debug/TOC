# Game Design — Tournament of Crows

Setting: the kingdom of **Crownhaven**, where knights compete for the **Crow's Crown**. Mascot: Sir Caws, a crow in a tiny crown.

## Shared rules
- 1–4 slots, each human (one device) or CPU. Humans and CPUs use the same controllers, physics, combat and scoring.
- Controls: move, jump, attack, block (+ pause). Attack while blocking = shield bash. Up/down aims sword attacks. One air jump.
- Placement points: 5 / 3 / 2 / 1. Ties share the better placement (1, 2, 2, 4).

## Events
| Event | Goal | Key rules | Length |
|---|---|---|---|
| Royal Joust | Unhorse rival | One action per pass. Attack window 0.15s wind-up + 0.22s active (perfect ±0.045s); block 0.08s raise + 0.34s hold (parry ±0.06s). Early = exposed. Perfect strike beats sloppy block; parry beats any strike. Best of three passes; unhorse wins outright. 2 players: one bout; 3: round robin; 4: semis, 3rd place, final. | 15–50s |
| Knight Fight | Last standing | 2 lives × 3 hearts, spike hazards, 75s. Time-up: lives, then hearts; tie at top → 20s sudden death. | 30–75s |
| King's Archery | Most points | Fixed positions, shared field, 45s, cooldown 0.42s. Standard +1 (bullseye +2), moving +2/+3, gold +5, King's portrait −3. Tie → 10s golden sudden death. | 45–55s |
| Capture the Crown | Hold the crown | Hits knock it loose; 0.9s holder protection; 1s re-grab delay; no points while camping (<40px in 3s); pits return the crown. 60s. | 60s |
| Castle Clash | Last on the bridge | Damage % raises knockback; 2 lives; bridge ends crumble from 18s; cannon fire escalates; 90s. | 20–90s |

## Modes
- **Tournament:** joust first, then the other events shuffled (3 or 5). Overall tie → sudden-death tie-break joust between tied knights.
- **Quick Play:** any event, any mix of humans/CPUs, instant rematch.
- **Royal Championship:** 1 human vs 3 named rivals over 5 events; three tiers (Easy/Normal/Hard), win to unlock the next.

## CPU knights
Eight personalities (Sir Clumsy, Lady Ironheart, Sir Bashalot, Lady Quickshot, The Royal Fool, Sir Cowardly, Sir Gallopsworth, The Black Knight) vary aggression, defence, accuracy, recklessness and reflexes. Skill (0–1) scales reaction time, timing/aim error, mistakes and block chance. CPUs see only on-screen state (with reaction delay); no input reading or rule exemptions.

## Progression (cosmetic only)
10 trophies; rewards unlock 4 armour colours, 2 helmets and 4 shield emblems. Career stats, archery/crown bests, championship records. Saved to `user://profile.cfg` with validation.
