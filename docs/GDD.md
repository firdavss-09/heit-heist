# HEAT & HEIST — Game Design Document

| Field | Value |
|---|---|
| **Title** | HEAT & HEIST |
| **Genre** | 3D multiplayer heist / pursuit action — asymmetric 2v2 |
| **Platform** | Steam (Windows target) |
| **Engine** | Godot 4.7.2-stable, `rendering_method="mobile"` |
| **Networking** | ENet authoritative server, 20 Hz tick |
| **Players** | 2v2 multiplayer (4 slots) + singleplayer with AI bots |
| **Art direction** | Stylized low-poly, flat-shaded, no external assets — all geometry is Godot greybox / procedural |
| **Performance target** | Intel UHD Graphics integrated GPU, 16 GB RAM laptop, 60 FPS at 720p, 30 FPS minimum at 1080p |
| **Document version** | 1.0 — 2026-12-08 |
| **Status** | Phase 1 scope (see §14) |

---

## Table of Contents

1. [Vision](#1-vision)
2. [Game Overview](#2-game-overview)
3. [Platform, Technology & Performance Targets](#3-platform-technology--performance-targets)
4. [Game State Machine](#4-game-state-machine)
5. [Roles & Slots](#5-roles--slots)
6. [Casing (Recon)](#6-casing-recon)
7. [Safehouse Planning](#7-safehouse-planning)
8. [The Heist](#8-the-heist)
9. [Dynamic Heat — Defence Levels 1–5](#9-dynamic-heat--defence-levels-15)
10. [Pursuit — Driver + Gunner Car Chase](#10-pursuit--driver--gunner-car-chase)
11. [Court & Jail](#11-court--jail)
12. [Economy, Shop & Progression](#12-economy-shop--progression)
13. [Singleplayer & AI Bots](#13-singleplayer--ai-bots)
14. [Game Loop, Win/Lose Conditions](#14-game-loop-winlose-conditions)
15. [Controls](#15-controls)
16. [Art Direction & Audio](#16-art-direction--audio)
17. [Technical Requirements](#17-technical-requirements)
18. [Phase 1 Scope](#18-phase-1-scope)
19. [Roadmap — Later Phases](#19-roadmap--later-phases)
20. [Open Questions](#20-open-questions)

---

## 1. Vision

**One sentence:** *Case the bank, crack it, and outrun the law — or do the time.*

HEAT & HEIST is a fast, replayable, asymmetric heist game. Two thieves plan and execute a bank robbery; two police officers try to stop them — first inside the bank, then in a high-speed Driver + Gunner car pursuit through the city. Every successful heist raises the city's **Heat**, so the next bank is harder: more cameras, lasers, armoured doors, extra guards, and finally SWAT. Getting caught is not a game over screen — it is a whole phase of the game: court, a sentence, and jail, with the choice to serve the time, attempt an escape, or buy your way out on bail.

**Design pillars:**

1. **Plan, then improvise.** Casing and planning genuinely change the heist. A weak point found in recon is a real door, vent, or timing window — not a stat bonus.
2. **Heat always rises.** Success makes the game harder. There is no comfortable farming loop; the city adapts to you.
3. **Every role matters.** Driver and Gunner are different jobs, on both teams. No passenger is dead weight.
4. **Getting caught is gameplay, not failure.** Jail is a phase with choices, risk, and a way back.
5. **Runs on anything.** A stylized low-poly look on Godot's mobile renderer means the game plays on an Intel UHD laptop — the machine most of our players actually own.
6. **Built, not bought.** Zero external assets. Every mesh, texture, and sound is procedural or greybox built in Godot, so the project is fully self-contained and legally clean.

**Target session:** 15–25 minutes per full loop (Casing → Planning → Heist → Pursuit → Verdict). A jail sentence adds up to 10 real minutes.

**Comparable games (feel, not clones):** *Payday 2* (planning + heist fantasy), *GTA Online* heists (crew roles, getaway driving), *Heat* / *Need for Speed* pursuits (driver/gunner chase), *Monaco* (small crew, weak points, escape).

---

## 2. Game Overview

| Aspect | Detail |
|---|---|
| **Core fantasy** | Thieves: pull off the perfect job. Police: stop it, then run them down. |
| **Match structure** | 4 fixed slots, 2v2. Empty slots are filled by AI bots (see §13). |
| **Match flow** | Casing → Planning → Heist → Pursuit → Verdict → Jail → Safehouse → (next Heist, Heat +1) |
| **Maps** | 1 bank interior + 1 city district (greybox, Phase 1). Later: multiple banks, districts, night/day variants. |
| **Match length** | ~15–25 min per loop; a full campaign is as many loops as the crew survives. |
| **Persistence** | Money, owned cars/weapons, Heat level, reputation, and jail record persist between sessions in a local profile (and, in multiplayer, on the host/server profile). |
| **Camera** | Third-person over-shoulder on foot; third-person chase cam in vehicles. |
| **Violence level** | Stylized, non-gory. Downed characters are "incapacitated", not killed. No blood. Target rating: PEGI 12 / ESRB Teen. |

---

## 3. Platform, Technology & Performance Targets

### 3.1 Platform

| Item | Decision |
|---|---|
| Storefront | Steam (Windows) |
| OS target | Windows 10/11 64-bit |
| Engine | Godot 4.7.2-stable |
| Renderer | `rendering_method="mobile"` (GLES3 / Compatibility path) — chosen for speed on weak GPUs, not for looks |
| Networking | ENet, authoritative server, 20 Hz tick (50 ms) |
| Language | GDScript for gameplay; C# not used in Phase 1 |
| Version control | Git; no external asset dependencies, so the repo stays small |

### 3.2 Target hardware (minimum — the design constraint)

| Component | Minimum | Recommended |
|---|---|---|
| CPU | Intel Core i5-8250U / AMD Ryzen 5 2500U (4 cores) | Intel Core i5-1135G7 or better |
| GPU | **Intel UHD Graphics 620** (integrated) | Intel Iris Xe / GTX 1650 |
| RAM | 8 GB | **16 GB** |
| Storage | 2 GB free (SSD preferred) | 2 GB SSD |
| Network | 2 Mbps, < 80 ms ping to host | 10 Mbps, < 40 ms |
| Display | 1280×720 | 1920×1080 |

The Intel UHD / 16 GB laptop is the **performance target**: if a scene cannot hold 60 FPS at 720p on that machine, the scene is too heavy and must be cut down, not the target raised.

### 3.3 Performance budget

| Budget item | Limit |
|---|---|
| Frame rate | 60 FPS @ 720p on target hardware; 30 FPS minimum @ 1080p |
| Draw calls (bank interior) | ≤ 120 |
| Draw calls (city pursuit) | ≤ 200 |
| Triangles on screen | ≤ 250,000 |
| Texture memory | ≤ 256 MB (all textures procedural / generated, no PBR maps) |
| Lights | 1 directional (sun/moon) + ≤ 6 point/spot lights per scene; no real-time shadows except the directional light |
| Physics bodies (active) | ≤ 60 |
| Network tick | 20 Hz server; client interpolation at render rate |
| Network bandwidth per client | ≤ 32 kbps upstream, ≤ 64 kbps downstream |

### 3.4 Why the mobile renderer

- The mobile renderer uses a clustered forward pipeline with cheap materials; it is the fastest Godot renderer on integrated GPUs.
- Stylized low-poly flat shading does not need the Compatibility renderer's full feature set or Forward+'s lighting — it needs draw-call discipline and low triangle counts, which the mobile renderer rewards.
- One renderer for all players keeps visual parity and removes a whole class of "works on my GPU" bugs.

---

## 4. Game State Machine

The whole game is one authoritative state machine, replicated from server to all clients. There is exactly one active state at a time.

```
                  ┌──────────────┐
                  │   SAFEHOUSE  │◄────────────────────────────┐
                  └──────┬───────┘                             │
                         │ start new job                       │ verdict: free /
                         ▼                                     │ sentence served /
                  ┌──────────────┐                             │ bail paid /
                  │    CASING    │                             │ escape success
                  └──────┬───────┘                             │
                         │ recon complete                      │
                         ▼                                     │
                  ┌──────────────┐                             │
                  │   PLANNING   │                             │
                  └──────┬───────┘                             │
                         │ plan locked                         │
                         ▼                                     │
                  ┌──────────────┐      heist failed /         │
                  │    HEIST     │───── crew downed ──────────►│
                  └──────┬───────┘      or vault empty         │
                         │ vault cracked,                      │
                         │ crew reaches getaway car            │
                         ▼                                     │
                  ┌──────────────┐      all robbers            │
                  │   PURSUIT    │───── captured ─────────────►│
                  └──────┬───────┘                             │
                         │ escaped (reach safe zone)           │
                         ▼                                     │
                  ┌──────────────┐                             │
                  │   VERDICT    │───── guilty ───────────────►│
                  └──────┬───────┘                             │
                         │ not guilty / charges dropped        │
                         ▼                                     │
                  ┌──────────────┐                             │
                  │     JAIL     │─────────────────────────────┘
                  └──────────────┘
```

### 4.1 State table

| State | Who is active | Duration | Server authority | Exit conditions |
|---|---|---|---|---|
| **Casing** | Thieves (on foot, unmasked, unarmed). Police are in a separate "patrol briefing" lobby and cannot see the thieves' positions. | 3 min (timer) or until both thieves press "Done" | Timer, weak-point discovery flags | Timer ends, or both thieves ready → Planning |
| **Planning** | Both thieves (in Safehouse UI). Police see a "thieves are planning" screen with a countdown and a loadout of their own. | No timer in singleplayer; 2 min in multiplayer | Plan lock (entry point, loadout) | Plan locked → Heist |
| **Heist** | All 4 players. Thieves inside the bank; police start outside in a patrol car and are dispatched on alarm. | Until vault cracked + crew exits, or crew downed, or 10 min timer expires | Alarm state, vault HP, guard AI, police dispatch | Vault looted + both thieves reach getaway car → Pursuit. Both thieves downed → Verdict. Timer expires → police raid, forced Verdict. |
| **Pursuit** | All 4 players, in cars (Driver + Gunner each side). | Until escape or capture, max 5 min | Vehicle physics (server), damage, roadblocks, escape-zone check | Robbers reach escape zone and hold it 5 s → Verdict (free). All robbers captured/down → Verdict (guilty path). Timer expires → robbers escape if outside police line-of-sight, else captured. |
| **Verdict** | Cutscene/UI. Court outcome computed from evidence gathered during Heist + Pursuit. | ~30 s | Sentence calculation | Always → Jail (if guilty) or Safehouse (if free) |
| **Jail** | Caught thief/thieves (and, in multiplayer, any convicted player). Free players wait in Safehouse and may pay bail. | Sentence length, max 10 min real time | Sentence timer, escape events | Time served → Safehouse. Escape success → Safehouse (Heat +1, wanted). Bail paid → Safehouse. Escape fail → +2 min added. |
| **Safehouse** | All players. Shop, Heat display, next-job selection, role swap. | Player-driven | Economy, Heat level | "Start next job" → Casing (Heat level applied) |

### 4.2 State rules

- **No state skipping.** The server rejects any client request to jump states (e.g. a client claiming "we escaped" during Heist).
- **Disconnect handling.** If a human disconnects mid-match, their slot is immediately taken over by a bot of the same difficulty (see §13). If the host disconnects, the server migrates to the lowest-ping remaining client (host migration, Phase 2; Phase 1: match pauses and offers "resume with bots" or "abandon").
- **Pause.** Only in singleplayer; multiplayer matches cannot be paused (server keeps ticking).
- **Persistence across states.** Money, Heat, reputation, and owned equipment persist through all states. A match that ends in Jail still keeps the money the crew managed to stash (see §11.4).

---

## 5. Roles & Slots

There are exactly **4 slots**. A human player picks one slot; every empty slot is filled by an AI bot.

| Slot | Team | Primary job | Secondary job | Starts with |
|---|---|---|---|---|
| **Robber_Driver** | Thieves | Drives the getaway car (Heist exit + Pursuit) | Carries the loot bag (slower on foot, cannot sprint while carrying) | Pistol, lockpick, getaway car keys |
| **Robber_Gunner** | Thieves | Fights / suppresses guards and police on foot; gunner seat in Pursuit | Cracks the vault (drill / hacking minigame) | Pistol, drill, smoke grenade ×1 |
| **Cop_Driver** | Police | Drives the police interceptor (Pursuit) | Deploys roadblocks (from the car, limited count) | Pistol, radio, patrol car keys |
| **Cop_Gunner** | Police | Fights / arrests on foot; gunner seat in Pursuit | Operates cameras and the alarm panel (can re-arm disabled cameras) | Pistol, handcuffs, taser |

### 5.1 Role notes

- **Any human may pick any slot.** There is no forced assignment; the lobby shows all four slots and players claim them first-come-first-served.
- **The Driver is not a passenger.** In Pursuit the Driver controls speed, steering, handbrake, and roadblock avoidance; the Gunner controls the mounted weapon / sidearm and calls out directions. Both jobs are needed to win a chase.
- **On-foot roles blur.** During the Heist both thieves can fight, pick locks, and carry loot — but only the Gunner can run the vault drill, and only the Driver can start the getaway car. This forces the pair to stay together and creates the classic "one cracks, one covers" beat.
- **Police on foot.** During the Heist the Cop_Gunner enters the bank on foot once the alarm sounds; the Cop_Driver stays with the patrol car at the bank entrance (blocking the front exit) until the Pursuit starts.
- **Downed, not dead.** A player reduced to 0 HP is *downed*: they lie on the ground, can be revived by their teammate (3 s channel, E), and can crawl slowly. A downed player who is not revived within 30 s is *captured* (thief) or *evacuated* (cop, respawns at the patrol car after 15 s). No permadeath inside a match.

### 5.2 Slot / bot fill matrix

| Humans in lobby | Bots fill |
|---|---|
| 1 (singleplayer) | 3 bots (see §13) |
| 2 | 2 bots |
| 3 | 1 bot |
| 4 | 0 bots (full PvP) |

---

## 6. Casing (Recon)

**Fantasy:** walk the streets around the bank like an ordinary citizen. Nobody knows you are a thief — yet.

### 6.1 Rules of Casing

- Both thieves spawn on foot, **unmasked and unarmed**, in the city district around the bank. They look like pedestrians (greybox: plain low-poly civilian models).
- **Suspicion meter (0–100).** Running, standing still in restricted areas, staring at the bank entrance, or bumping into guards raises suspicion. At 100, a guard confronts the thief: the thief must leave the area (walk away 20 m) or the Casing phase ends early with **Heat +1** for the coming heist (the bank was warned). Suspicion decays 5/s when the thief behaves normally (walking on sidewalks, away from the bank).
- **Police cannot see the thieves.** During Casing the police players are in a separate briefing screen (they see the city map, their patrol routes, and a countdown). This is deliberate: Casing is the thieves' phase.
- **Duration:** 3 minutes, or until both thieves press "Done" (F). The timer is visible to both thieves.
- **No weapons, no masks, no crime.** Any hostile action (attacking a guard, breaking a window) instantly ends Casing, raises Heat +1, and skips to Planning with zero weak points found.

### 6.2 Weak points — 0/3

There are exactly **three weak points** to find. Each is a physical, discoverable thing in the world — found by walking close to it and holding **E** for 2 s ("Observe"). A found weak point is marked on the planning map and changes the Heist.

| # | Weak point | Where it is | How to find it | What it changes in the Heist |
|---|---|---|---|---|
| 1 | **Sewer entrance** | An alley behind the bank: a rusted manhole / drain grate in the ground, partly hidden behind dumpsters | Walk into the back alley; the grate glints. Hold E to observe. Requires walking *behind* the bank — the most suspicious area (suspicion rises faster there) | Unlocks a **sewer entry** in Planning. The crew enters through the basement, bypassing the front door, the lobby cameras, and the first guard patrol. The sewer tunnel is dark and narrow (single file), and the exit grate inside the basement is noisy to open (10 s, loud — nearby guards investigate if not distracted) |
| 2 | **Ventilation shaft** | On the bank roof: a large rooftop vent unit with a removable grille, reachable by a fire-escape staircase on the side of the building | Climb the fire escape (hold E at the ladder). The roof is a restricted area — suspicion rises fast and a guard patrols the roof every 60 s | Unlocks a **roof / vent entry**. The crew drops through the vent into the vault antechamber, skipping the lobby *and* the teller hall. The vent is a one-way drop (no climbing back out), and the landing makes noise. Best paired with the guard-shift weak point |
| 3 | **Night guard shift change** | The guard booth at the side entrance: a duty roster pinned to the booth window, and the guards themselves changing over at a fixed time | Observe the roster on the booth window (E), or watch the two guards swap posts | Reveals a **4-minute window** in the Heist timer during which only **one guard** is on duty instead of two (the other is in the break room). The window is shown on the Heist HUD as a countdown. Planning can choose to start the Heist *inside* that window (start time offset) |

**Finding 0/3** is a valid outcome: the crew goes in through the front door, in daylight, with full defences. Finding all 3/3 is the "perfect plan" — but it costs time and suspicion risk, and the police get a longer briefing (they see that the thieves spent a long time casing, which raises *their* starting alertness slightly — see §9).

### 6.3 Casing rewards summary

| Weak points found | Planning options unlocked | Heist difficulty effect |
|---|---|---|
| 0 | Front door only | Full defences, 2 guards on duty |
| 1 (sewer) | + Sewer entry | Bypass lobby; noisy basement entry |
| 1 (vent) | + Roof / vent entry | Bypass lobby + teller hall; one-way drop |
| 1 (shift) | + Shift-window start time | 4-min window with 1 guard on duty |
| 2 (any) | Both unlocked entries / window | Combine: e.g. sewer entry *during* the shift window |
| 3 (all) | All of the above | Easiest entry, but police briefing is longer and their first response is 10 s faster |

---

## 7. Safehouse Planning

**Fantasy:** the crew around a table, a map of the bank, and a shopping list. This is where Casing pays off.

### 7.1 The planning map

- A top-down 2D map of the bank (greybox floor plan) is shown in the Safehouse UI. Found weak points appear as markers; unfound ones are absent (not even hinted at).
- The crew picks **one entry point** from the unlocked options: Front Door, Sewer (if found), Roof Vent (if found).
- The crew picks a **start time**: Normal (full guard complement) or Shift Window (if found) — the shift window is a start-time offset, not a separate entry.
- The map also shows: vault location, guard patrol routes (only routes the thieves observed during Casing — unobserved routes are drawn as "?" dotted lines), camera positions (only cameras the thieves saw), and the getaway car spawn point.
- **Police view:** police players do *not* see the plan. They see a generic "thieves are planning" screen, their own patrol-car loadout, and the city map with roadblock slots.

### 7.2 Loadout / equipment choice

Each thief picks a loadout before the Heist locks. Equipment is bought with crew money (see §12) and is **consumed on use** (or lost if the thief is captured — see §11.4).

| Slot | Options (Phase 1) | Effect |
|---|---|---|
| Weapon | Pistol (default) / SMG / Shotgun | Damage, fire rate, range — see §12 price table |
| Tool 1 | Lockpick (default) / Drill (Gunner only, required for vault) / Glass cutter | Lockpick: open locked doors silently (3 s). Drill: vault cracking. Glass cutter: silent window entry (front-door plan only) |
| Tool 2 | Smoke grenade / EMP pulse / Medkit | Smoke: blocks camera/guard vision 10 s. EMP: disables cameras + lasers in a 10 m radius for 15 s (one use). Medkit: revive a downed teammate instantly |
| Armour | None / Light vest / Heavy vest | Light: +25 HP, −5% speed. Heavy: +50 HP, −15% speed |
| Mask | (cosmetic in Phase 1; later: mask choice affects police identification speed) | — |

- The Driver *must* take the lockpick or the getaway car cannot be started quickly (hotwire takes 15 s without it).
- The Gunner *must* take the drill, or the vault cannot be cracked (the vault has no other opening method in Phase 1).
- Loadout is locked when both thieves press "Ready". The police get a 15 s "dispatch" countdown, then the Heist starts.

### 7.3 Planning UI requirements

- One screen, no nested menus deeper than two levels (Map → Entry; Shop → Item).
- Every choice shows its consequence in plain text ("Sewer entry: bypass lobby. Noisy grate — 10 s to open.").
- The plan summary is shown to both thieves and stored on the server; the Heist spawns the crew at the chosen entry.

---

## 8. The Heist

**Fantasy:** masks on, in and out before the city knows what happened.

### 8.1 Phases inside the Heist

| Phase | What happens |
|---|---|
| **Entry** | Crew spawns at the chosen entry point. Front door: walk in as "customers" until masks go on (press M — masks on = alarm risk if a guard sees you). Sewer: crawl the tunnel, open the grate (10 s, noisy). Vent: drop in (one-way, landing noise). |
| **Infiltration** | Move through the bank to the vault. Avoid or neutralize guards and cameras. Lockpick doors, cut glass, use smoke/EMP. Loot optional side targets: teller drawers ($500 each, 3 s each), safety-deposit boxes ($1,000 each, 5 s each, only with the drill). |
| **Vault** | The Gunner runs the drill minigame (hold E, keep the drill in the green zone — a moving needle; slipping out of the zone damages the drill and makes noise). Drill time: 60 s base (reduced by better drills). The vault door opens; the crew grabs the loot bags (each bag $5,000; 3 bags in the vault; carrying a bag slows movement 20% and blocks sprinting). |
| **Alarm** | The alarm triggers when: a guard spots a masked thief, a camera spots a masked thief for 3 s, the vault drill makes too much noise (drill slip ×3), or the 10-min Heist timer expires. On alarm: police are dispatched (Cop_Gunner enters on foot after 30 s; Cop_Driver blocks the front with the patrol car), all guards converge on the vault, and the Pursuit exit is armed. |
| **Exit** | The crew must reach the getaway car (spawned in the alley / street per the plan) with at least one loot bag and both thieves alive (a downed thief can be carried — 50% speed — or left behind, which guarantees their capture and a heavier sentence). Reaching the car with the Driver at the wheel starts the **Pursuit** state. |

### 8.2 Bank layout (greybox, Phase 1)

```
        ┌─────────────────────────────────────────────┐
        │ ROOF — vent unit (weak point 2)             │
        ├─────────────────────────────────────────────┤
        │ TELLER HALL — 4 teller drawers, 2 cameras   │
        │  ┌──────────┐                               │
        │  │  VAULT   │  ◄── vault antechamber         │
        │  │ (3 bags) │      (vent drops here)         │
        │  └──────────┘                               │
        │ LOBBY — front door, guard booth, 2 cameras  │
        ├─────────────────────────────────────────────┤
        │ BASEMENT — sewer grate (weak point 1)       │
        └─────────────────────────────────────────────┘
        Alley (getaway car) ◄── side / back exit
```

- All rooms are greybox: flat-shaded low-poly boxes, coloured per room (lobby = warm beige, vault = steel grey, basement = dark green). No textures.
- Guard patrol routes: two guards, looping waypoints through lobby → teller hall → vault antechamber. One guard during the shift window.
- Cameras: fixed, rotating 90° sweep, 15 m range, 60° cone. A camera that sees a masked thief for 3 s triggers the alarm. Cameras can be disabled by EMP (15 s) or shot (loud, alerts guards).

### 8.3 Stealth vs. loud

- **Stealth (no alarm before vault opens):** "Ghost" bonus — +20% money, +reputation, police response in Pursuit is 10 s slower.
- **Loud (alarm before vault opens):** no bonus, guards converge, police arrive faster, but the crew can still finish — loud is a valid strategy, just more expensive in ammo, health, and Heat.
- **Civilian hostages (Phase 2+):** not in Phase 1. In Phase 1 the bank is empty of civilians (night heist).

---

## 9. Dynamic Heat — Defence Levels 1–5

**Core rule:** after each **successful** heist (crew escapes with money), the city's Heat level rises by 1 for the next heist, up to level 5. A failed heist (crew captured, no money) does **not** raise Heat, but it does raise the crew's wanted level (see §11.4). Heat never decreases on its own — it only resets when the crew is wiped (all members jailed at once) or when the player starts a new campaign profile.

Heat is displayed in the Safehouse as a 5-segment meter with a label ("The city is watching").

### 9.1 Heat table

| Heat | Name | New defence | Gameplay effect (cumulative — each level keeps all previous levels) |
|---|---|---|---|
| **1** | **Cameras** | CCTV cameras in lobby, teller hall, vault antechamber | Cameras sweep 90°, 15 m range, 60° cone. 3 s of exposure triggers the alarm. Cameras can be disabled by EMP (15 s) or shot (loud). *Baseline: this is the starting level for a new campaign.* |
| **2** | **Lasers** | Laser grids in the vault antechamber and the vault corridor | Thin red laser beams cross the corridor. Crossing a beam triggers the alarm instantly (no 3 s grace). Beams can be seen (red lines) and avoided by crouching under / jumping over specific gaps, or disabled for 15 s by EMP. Lasers are off during the guard shift window (the guards disable them for cleaning — a detail the roster weak point reveals). |
| **3** | **Armoured doors** | The vault antechamber door and the vault door are armoured | Lockpick no longer works on armoured doors. They must be drilled (Gunner, +20 s each) or blown with a breaching charge (shop item, loud, alerts all guards). The front door is also reinforced: the "walk in as customers" entry now requires a forged ID (shop item) or the crew must use the sewer / vent entry. |
| **4** | **Extra guards** | +2 guards (4 total), one with a shotgun, one patrolling the roof | Guard count doubles. Patrol routes overlap, so blind spots shrink. The roof guard patrols the vent unit — the vent entry is now watched (dropping in while the roof guard is present triggers the alarm immediately). The shotgun guard deals double damage at close range. Guard shift window still leaves 2 guards on duty instead of 1. |
| **5** | **SWAT** | A SWAT team (4 officers, heavy armour, SMGs) is stationed in a van outside the bank | On alarm, SWAT breaches the bank 45 s after the alarm (instead of the normal police 30 s foot response, SWAT comes *as well*). SWAT officers have 150 HP, move in pairs, and use flashbangs (screen white-out 2 s) before entering a room. The Pursuit also starts with **two** police cars (the second is a bot-driven interceptor). At Heat 5 the crew should be using the best cars, weapons, and EMPs — or hitting a different bank (Phase 2: bank selection). |

### 9.2 Heat effects outside the bank

| Effect | Detail |
|---|---|
| Police response time (Heist) | Heat 1: 30 s. Heat 2: 25 s. Heat 3: 20 s. Heat 4: 15 s. Heat 5: 10 s + SWAT at 45 s |
| Pursuit starting roadblocks | Heat 1–2: 0. Heat 3: 1. Heat 4: 2. Heat 5: 3 |
| Police car performance | Heat 1–2: standard interceptor. Heat 3+: interceptor +10% top speed. Heat 5: second interceptor (bot) joins |
| Casing suspicion | Suspicion rises 10% faster per Heat level above 1 (the city knows your face) |
| Bounty / wanted level | Each Heat level adds $1,000 to the crew's bounty, which is added to any court fine (see §11) |

### 9.3 Heat and the weak points

- Weak points are **re-found every job**: the sewer grate, vent, and roster are in the same places, but the Casing phase must be played each time (the city changes the roster and the grate is re-welded — in fiction; in mechanics, the flags reset).
- At Heat 4+, the roof guard makes the vent weak point harder to *use*, but it is still findable. At Heat 3+, the armoured front door makes the sewer/vent entries much more valuable — this is the intended counter-play: as Heat rises, recon matters more, not less.

---

## 10. Pursuit — Driver + Gunner Car Chase

**Fantasy:** the getaway. One drives, one shoots, the city tries to box you in.

### 10.1 Setup

- Triggered when the Robber_Driver sits in the getaway car and presses E ("Go"), with at least one thief in the car. The second thief has 10 s to get in, or the car leaves without them (they are captured on foot — a heavy sentence; see §11).
- Both teams spawn in cars on the city streets: robbers in the getaway car, police in the interceptor(s). The Cop_Gunner is in the interceptor's gunner seat; the Cop_Driver drives.
- The city district is a greybox grid: ~8×8 blocks, 2-lane roads, intersections, a few ramps/alleys, and one highway ring. All buildings are low-poly boxes with flat colours; collisions are simple box colliders.

### 10.2 Roles in the car

| Seat | Controls | Can do | Cannot do |
|---|---|---|---|
| **Driver** | W/S accelerate/brake, A/D steer, Space handbrake, Shift boost (if nitro equipped) | Drive, ram, use nitro, choose the route | Fire weapons (hands on the wheel) |
| **Gunner** | Mouse aim, LMB fire (sidearm / mounted weapon), R reload, Q throw spike strip (police) / smoke (robbers) | Shoot at the other car, shoot out tyres, call out directions (voice/chat) | Drive or steer |

- **Gunner weapon:** robbers use their equipped weapon (pistol/SMG/shotgun) fired from the window; police use a mounted SMG with a 30-round magazine and a 2 s reload. Shooting is hitscan with spread that grows with the car's speed.
- **Tyre shots:** hitting a tyre (small target, 3 hits) bursts it: that car's top speed −30% and handling worsens (pulls to one side). Tyres cannot be repaired mid-pursuit.

### 10.3 Vehicle damage & health

| Vehicle | HP | Notes |
|---|---|---|
| Getaway car (stock sedan) | 100 | Bought/upgraded cars have more (see §12) |
| Police interceptor (stock) | 120 | Slightly tougher; Heat 3+ adds armour (+20 HP) |

- Damage sources: collisions with traffic/buildings (5–15 HP by speed), gunfire (2 HP per hit on bodywork, 5 HP per hit on engine block — the engine is a weak point at the front), spike strips (instant tyre burst + 10 HP), roadblock collision (25 HP).
- **At 0 HP:** the car is disabled (smoke, stops, cannot restart). The occupants must continue on foot — on foot, a thief is captured if a police officer gets within 3 m and presses E ("Arrest"), and a cop on foot is simply out of the chase (they must run back to a car, which effectively ends their pursuit role).
- **Repair:** no mid-pursuit repair. Between jobs, cars are repaired automatically in the Safehouse for a fee (10% of the car's value, or free if the crew escaped cleanly).

### 10.4 Escape conditions (robbers win the Pursuit)

The robbers escape when **all** of the following hold:

1. The getaway car (or, if disabled, both thieves on foot) enters the **Escape Zone** — a marked district on the city edge (a tunnel / bridge out of the district, shown on the minimap).
2. They remain inside the zone for **5 seconds** without a police car also being inside the zone.
3. At least one loot bag is in the car (or carried by a thief in the zone).

If the timer (5 min) expires and the robbers are **outside** police line-of-sight (no police officer or camera has seen them for 10 s), they escape. Otherwise they are captured.

### 10.5 Capture conditions (police win the Pursuit)

The police win when **any** of the following holds:

1. **Both thieves are downed/captured.** A thief is captured when: their car is disabled AND a police officer gets within 3 m and presses E; or they are downed on foot and not revived within 30 s while a police officer is within 10 m.
2. **The getaway car is disabled and both thieves are on foot inside the police cordon** (the cordon is a radius around the disabled car that shrinks over 60 s — a visible circle on the map).
3. **The 5-min timer expires** while the robbers are in police line-of-sight.

If only **one** thief is captured, the other may still escape — the captured thief goes to Verdict/Jail alone, and the escaped thief keeps their share of the money (see §11.4).

### 10.6 Roadblocks

- The Cop_Driver can deploy roadblocks from the police car: press **R** (in car) to place a roadblock **ahead** on the current road (the game picks the next intersection on the robbers' route, shown as a preview). Limited count: 2 per pursuit (3 at Heat 5).
- A roadblock is two police cars parked across the road + a spike strip. Ramming it at speed costs 25 HP and bursts a tyre; stopping and reversing around it costs time. The robbers can also shoot the spike strip to disable it (3 hits) before driving through.
- Roadblocks take 5 s to set up after placement (officers "arrive") — the robbers see a warning marker and can change route.
- The number of roadblocks the police *start* with depends on Heat (§9.2): at Heat 3+ the city pre-places 1–3 roadblocks before the Pursuit even starts.

### 10.7 Traffic & city hazards (Phase 1: minimal)

- **Traffic cars:** greybox civilian cars drive fixed loops on the roads. They are obstacles (collision = damage) and cover (they block line-of-sight for gunfire). Hitting a traffic car raises the crew's fine (+$500 per car, added to the court fine) and raises Heat by 0 — it does not raise Heat, but it does raise the fine.
- **No pedestrians in the road** in Phase 1 (keeps the rating and the physics simple).
- **Minimap:** all players see a top-down minimap with: their car, their teammate's car, the escape zone, roadblocks, and (for police only) the robbers' last known position (updated every 5 s, or live if a police officer has line-of-sight).

---

## 11. Court & Jail

**Fantasy:** you got caught. Now the city decides what you owe — and you decide how to pay it.

### 11.1 Verdict

After a Pursuit ends in capture (or a Heist ends with the crew downed), the game cuts to the **Verdict** screen: a courtroom UI (greybox courtroom, judge silhouette, gavel sound).

The sentence is computed from **evidence**, not random:

| Evidence | Sentence effect |
|---|---|
| Base charge: bank robbery | 4 years |
| Each loot bag recovered by police | +1 year |
| Each guard / officer incapacitated | +1 year (max +2) |
| Each traffic car hit in Pursuit | +0.5 year (rounded down in total) |
| Ghost (no alarm before vault) — if caught anyway | −1 year (the court has less evidence) |
| First offence (no prior convictions) | −1 year |
| Heat bounty | +$1,000 fine per Heat level (fine, not years) |

**Sentence range:** 1–10 years in-game. The in-game years are converted to real time at **1 year = 1 minute**, capped at **10 minutes** real time. A 10-year sentence = 10 minutes in jail. A 1-year sentence = 1 minute.

| In-game sentence | Real jail time |
|---|---|
| 1–2 years | 1–2 min |
| 3–5 years | 3–5 min |
| 6–8 years | 6–8 min |
| 9–10 years | 9–10 min (cap) |

### 11.2 Jail — the phase

The jailed player spawns in a greybox prison: a cell block, a yard, a canteen, and a laundry/workshop. The player can walk around (third-person), talk to NPC inmates (greybox, one-line barks), and use the time. Jail is **not** a loading screen — it is a small playable space.

**While in jail, the player can:**

| Action | How | Effect |
|---|---|---|
| **Serve time** | Do nothing (or do prison jobs: laundry, workshop — simple hold-E tasks that pay $50/min in prison scrip) | Timer counts down. On release, the player returns to the Safehouse with their record updated. |
| **Escape attempt** | Find and use an escape route: (a) the laundry vent (needs a smuggled screwdriver — bought from an inmate for $200 scrip), (b) the yard fence during the 2-min exercise window (needs a distraction — start a fight, which risks +2 min if caught), (c) the infirmary window (needs a guard to be bribed — $500 scrip, one guard, one chance) | Success: the player escapes, returns to the Safehouse, but Heat +1 and a permanent "Escaped convict" flag (police response 5 s faster forever, or until a new campaign). Failure: +2 min added to the sentence, and that escape route is locked for the rest of this sentence. |
| **Bail** | A free teammate (or the player, from their own money) pays bail from the Safehouse UI | Bail = $2,000 + $500 per year of sentence. Paying bail releases the player immediately, no Heat change, but the money is gone. Bail is only available after 1 min of the sentence has been served (the court needs time to process it). |
| **Wait for a teammate** | If both thieves are jailed, they share the cell block and can plan the next job together (the planning map is available in jail — a nice touch: planning the next heist from inside). | — |

### 11.3 Jail timer rules

- The timer runs in **real time** and only while the player is connected (disconnecting pauses the timer — no free pass for quitting).
- The timer is server-authoritative; the client cannot fake it.
- If the player's sentence is 10 min and they escape at minute 8, they serve nothing further — but the escape flag applies (§11.2).
- A player who is jailed while their teammate is free: the free player can keep playing (Casing for the next job is locked until the jailed player is released — the crew is incomplete, so the Safehouse waits; the free player can shop, change loadout, and pay bail in the meantime).

### 11.4 Effect of a sentence on money & reputation

| Consequence | Detail |
|---|---|
| **Recovered loot** | Any loot bag the police recovered (bags in the car at capture, or dropped bags) is **lost** — it goes back to the bank. |
| **Stashed money** | Money the crew **stashed** before the Pursuit (bags dropped at a stash point — Phase 2) is kept. In Phase 1 there is no stash point, so: if at least one thief escaped with a bag, that bag's money is kept; if both were captured, **all** loot money from that job is lost. |
| **Kept money** | Money earned in *previous* jobs and already banked in the Safehouse is never lost. Only the current job's loot is at risk. |
| **Equipment** | A captured thief loses their equipped weapon and tools (they are confiscated). Armour is kept (it was under their clothes). The free thief keeps everything. |
| **Fines** | The court fine (Heat bounty + traffic damage) is deducted from the crew's banked money. If the crew cannot pay, the fine is converted to +1 year per $1,000 unpaid (added to the sentence, still capped at 10 years / 10 min). |
| **Reputation** | Each conviction: Street Rep −10 (thieves respect a crew that does the time without snitching — actually, see below). Each successful escape from jail: Street Rep +15 ("he walked out of prison"). Each bail: Street Rep −5 ("bought his way out"). |
| **Wanted level** | Each conviction adds a permanent +5 s faster police response for the *next* job only (it decays after one successful heist). The "Escaped convict" flag is permanent for the campaign. |

**Reputation (Street Rep, 0–100):** affects shop prices (−1% per 10 Rep, max −10%) and which cars/weapons are offered (some items require Rep 30+ / 50+). Rep is gained by successful heists (+10), ghost heists (+15), and jail escapes (+15); lost by convictions (−10) and by abandoning a downed teammate (−20 — the crew remembers).

---

## 12. Economy, Shop & Progression

### 12.1 Money

| Source | Amount |
|---|---|
| Teller drawer (each) | $500 |
| Safety-deposit box (each) | $1,000 |
| Vault loot bag (each, 3 per vault) | $5,000 |
| Ghost bonus (no alarm before vault opens) | +20% of job total |
| Prison job (laundry / workshop, per min) | $50 (prison scrip, not real money — see §11.2) |

**Typical job totals:** a loud front-door job with 1 bag ≈ $5,000–$6,500. A ghost job with all 3 bags + side loot ≈ $17,000–$20,000. A Heat 5 job pays the same as a Heat 1 job — the money does not scale with Heat, which is exactly why the player must spend it on better gear (see §12.3).

**Money is shared (crew wallet).** Both thieves draw from one wallet. In multiplayer, the wallet belongs to the crew (the host's profile); in singleplayer it belongs to the player. There is no splitting or stealing from your partner.

### 12.2 Shop — price table (Phase 1)

The shop is in the Safehouse. Prices are in dollars. Items marked ★ require Street Rep.

#### Weapons

| Weapon | Price | Damage | Fire rate | Magazine | Notes | Rep req. |
|---|---|---|---|---|---|---|
| Pistol (default) | $0 (owned) | 25 | Semi, 4/s | 12 | Starting weapon | — |
| SMG | $2,500 | 18 | Auto, 10/s | 30 | Best in cars (Gunner) | — |
| Shotgun | $3,000 | 12 × 6 pellets | Pump, 1/s | 6 | Devastating close range; useless at distance | — |
| Rifle | $6,000 | 40 | Semi, 3/s | 20 | Long range; best on foot | 30 ★ |
| Heavy SMG | $8,000 | 22 | Auto, 12/s | 40 | Top-tier gunner weapon | 50 ★ |

#### Tools & consumables

| Item | Price | Effect |
|---|---|---|
| Lockpick (default) | $0 (owned) | Opens locked doors silently (3 s) |
| Drill Mk I (default for Gunner) | $0 (owned) | Vault cracking, 60 s |
| Drill Mk II | $4,000 | Vault cracking, 40 s; quieter (fewer noise events) |
| Glass cutter | $1,500 | Silent window entry (front-door plan) |
| Breaching charge | $2,000 (per use) | Opens armoured doors instantly; loud, alerts all guards |
| Forged ID | $1,000 (per use) | Walk in the armoured front door (Heat 3+) as a "customer" |
| Smoke grenade | $500 (per use) | Blocks vision 10 s |
| EMP pulse | $1,500 (per use) | Disables cameras + lasers in 10 m for 15 s |
| Medkit | $800 (per use) | Instant-revives a downed teammate |
| Screwdriver (jail) | $200 scrip | Needed for the laundry-vent escape |

#### Armour

| Armour | Price | Effect |
|---|---|---|
| None | $0 | — |
| Light vest | $1,500 | +25 HP, −5% speed |
| Heavy vest | $3,500 | +50 HP, −15% speed |

#### Cars (getaway)

| Car | Price | HP | Top speed | Handling | Notes | Rep req. |
|---|---|---|---|---|---|---|
| Sedan (default) | $0 (owned) | 100 | 100% (baseline) | Baseline | Starting car | — |
| Muscle car | $7,500 | 120 | 115% | Worse turning, better ramming | Ramming damage +50% | — |
| Sports car | $12,000 | 90 | 130% | Best turning | Fastest; fragile — one bad crash and it is done | 30 ★ |
| Armoured van | $15,000 | 200 | 85% | Slow turning | Carries 5 loot bags instead of 3; near-immune to small-arms fire on the body (tyres still vulnerable) | 50 ★ |
| Nitro kit (upgrade, any car) | $5,000 | — | +20% for 5 s (Shift, 2 uses per pursuit) | — | One kit per car; refills between jobs | — |

#### Police cars (for the police players — bought with the *police* budget)

Police players have their own budget, earned by stopping heists (see §12.3). Their shop is the "Motor Pool".

| Item | Price | Effect |
|---|---|---|
| Interceptor (default) | $0 (owned) | 120 HP, baseline police car |
| Interceptor armour | $3,000 | +30 HP |
| Interceptor engine | $5,000 | +10% top speed |
| Spike strip kit | $2,000 | +1 roadblock deployment per pursuit (max 3) |
| Helicopter support (Heat 5, one use per pursuit) | $10,000 | A bot helicopter follows the robbers and marks their live position for 30 s (no weapons) |

### 12.3 Progression & persistence

- **Thieves progress** by earning money → buying better weapons, tools, cars → surviving higher Heat → earning more Rep → unlocking better gear. The loop is the game.
- **Police progress** by stopping heists: a stopped heist pays the police team $2,000 each (from the city budget, not from the thieves); a capture pays $1,000 per captured thief; a recovered loot bag pays $500. Police spend on Motor Pool upgrades. Police Rep ("Commendations") unlocks the helicopter and better interceptors.
- **Persistence:** money, owned items, Heat, Rep, and jail record are saved in a local profile (`user://profile.json`) after every state transition. In multiplayer the host's profile is authoritative for the crew wallet; clients keep their own police/thief personal stats.
- **No microtransactions, no premium currency.** One currency (dollars), earned in-game only.
- **New campaign:** resets Heat to 1, money to $0, Rep to 0, and clears owned items (keeps the default pistol, lockpick, drill, sedan). The player can start a new campaign at any time from the Safehouse.

---

## 13. Singleplayer & AI Bots

### 13.1 The singleplayer premise

One human + **three AI bots** fill the four slots. The human can pick **any** slot — including a police slot (playing as the law against bot thieves is a supported mode, and a good way to learn the bank layout).

| Human picks | Bots fill |
|---|---|
| Robber_Driver | Robber_Gunner, Cop_Driver, Cop_Gunner |
| Robber_Gunner | Robber_Driver, Cop_Driver, Cop_Gunner |
| Cop_Driver | Robber_Driver, Robber_Gunner, Cop_Gunner |
| Cop_Gunner | Robber_Driver, Robber_Gunner, Cop_Driver |

### 13.2 Bot roles — what each bot does

| Bot | On foot (Heist) | In car (Pursuit) | Special |
|---|---|---|---|
| **Robber_Driver bot** | Follows the Gunner, carries loot bags, covers the rear. Starts the getaway car and waits at the exit. | Drives: follows the escape route (shortest path to the escape zone, avoiding known roadblocks), rams through roadblocks only if HP > 50. | Will wait 10 s for the human at the car, then leave (and the human is captured — the bot is loyal, but not suicidal). |
| **Robber_Gunner bot** | Runs the vault drill, picks locks, shoots guards. Prioritises the vault, then loot, then fighting. | Gunner: aims at the nearest police car, prioritises tyres when the police car is ahead, bodywork when alongside. | Calls out targets ("Interceptor on our left!") via on-screen text. |
| **Cop_Driver bot** | Stays with the patrol car at the bank entrance, blocking the front exit. | Drives: pursues the getaway car (pure pursuit steering + intercept prediction), deploys roadblocks ahead on the robbers' route when the robbers are > 100 m away. | Ramming: will ram the getaway car if its HP is higher. |
| **Cop_Gunner bot** | Enters the bank on alarm, clears rooms methodically, attempts arrests (E within 3 m of a downed thief). | Gunner: aims at the getaway car, prioritises the engine block, then tyres. | Will revive a downed Cop_Driver bot (3 s channel). |

### 13.3 Bot difficulty levels

Set in the lobby / Safehouse ("Bot difficulty"). Applies to all bots in the match.

| Difficulty | Reaction time | Aim error | Driving skill | Notes |
|---|---|---|---|---|
| **Easy** | 1.2 s | ±15° | Cautious: brakes early, avoids ramming, takes wrong turns sometimes | For learning the game. Police bots rarely deploy roadblocks. |
| **Normal** | 0.7 s | ±8° | Competent: clean lines, occasional mistakes under pressure | Default. The intended experience. |
| **Hard** | 0.4 s | ±4° | Aggressive: late braking, rams, cuts corners, uses nitro | For experienced players. Police bots coordinate roadblocks. |
| **Expert** | 0.25 s | ±2° | Near-perfect lines, predicts the player's route | For players who have beaten Heat 5. Police bots pre-place roadblocks and focus fire on tyres. |

- Difficulty also scales bot HP slightly: Easy −20% HP, Hard +10% HP, Expert +20% HP. (The human's HP never changes.)
- **Bot transparency:** bots are labelled with a small "BOT" tag above their name in the lobby and in-game, so the player always knows who is human.
- **Bot replacement:** if a human disconnects mid-match, a bot of the *current* difficulty takes over their slot instantly, keeping their loadout and position. If a human joins a match in progress (Phase 2 feature), they replace a bot.

### 13.4 Bot implementation notes (Phase 1)

- Bots use Godot `NavigationAgent3D` on the bank/city navigation meshes for movement, and a simple finite-state machine (Patrol / Chase / Attack / Flee / Revive / Drive) for decisions. No machine learning, no behaviour trees in Phase 1.
- Bot driving uses waypoint following on the road network (a hand-placed waypoint graph, not full pathfinding at speed) + a simple pursuit steering model (seek the target's predicted position 1 s ahead).
- Bot decisions tick at 10 Hz (every other server tick) to save CPU on the target hardware.
- All bot logic runs on the **server** (authoritative); clients only render the result. This is what makes singleplayer and multiplayer the same code path: in singleplayer, the "server" is local.

---

## 14. Game Loop, Win/Lose Conditions

### 14.1 The core loop (one job)

```
Casing (find weak points)
  → Planning (pick entry + loadout)
    → Heist (get in, crack the vault, get out)
      → Pursuit (outrun the police)
        → Verdict (court)
          → Jail (if caught) or Safehouse (if free)
            → Spend money, check Heat (now +1 if the job succeeded)
              → Next job (harder)
```

### 14.2 Win conditions

| Who | Win | Reward |
|---|---|---|
| Thieves | Escape the Pursuit with ≥ 1 loot bag | Keep the money, Heat +1, Rep +10 (+15 ghost) |
| Thieves (partial) | One thief escapes with a bag, the other is captured | Escaped thief keeps their bag's money; captured thief goes to Jail; Heat +1 (the job still succeeded) |
| Police | Capture both thieves, or recover all loot bags | $2,000 each + $1,000 per capture + $500 per bag; thieves' Heat does not rise |
| Police (partial) | Capture one thief / recover some bags | Partial payout; the escaped thief keeps what they carried |

### 14.3 Lose conditions

- **Thieves lose a job** when both are captured (all loot lost, fines, jail) — but the *campaign* continues after jail. There is no "game over" screen for a single failed job.
- **Campaign loss (the only true game over):** the crew's banked money falls below $0 *and* both thieves are jailed at the same time with no money for bail — the crew is broke and locked up. The game offers "New campaign" (reset) or "Continue in debt" (a loan shark lends $2,000 at 50% interest, repayable from the next job — a Phase 2 feature; in Phase 1, the offer is simply "New campaign").
- **Police lose a job** when the thieves escape. There is no campaign loss for police — they just lose the payout and the thieves' Heat rises.

### 14.4 Session end

- A player can leave to the main menu from the Safehouse at any time; progress is saved. Leaving mid-Heist/Pursuit counts as a capture for the leaver (their slot becomes a bot, and if that bot is captured, the leaver's record shows a conviction — quitting mid-job has a cost, by design).

---

## 15. Controls

### 15.1 On foot (Casing / Heist / Jail)

| Input | Action |
|---|---|
| W / A / S / D | Move |
| Mouse | Look / aim |
| Shift | Sprint (not while carrying a loot bag) |
| C / Ctrl | Crouch (needed to pass under laser gaps) |
| Space | Jump / vault low obstacles |
| E | Interact (hold to observe / pick lock / crack / revive / arrest / open) |
| LMB | Fire weapon |
| R | Reload |
| 1 / 2 / 3 | Weapon / Tool 1 / Tool 2 |
| Q | Use Tool 2 (smoke / EMP / medkit) |
| F | Mark "Done" (Casing) / call out to teammate |
| M | Mask on / off (Heist only; masks on = alarm risk if seen) |
| Tab | Scoreboard / objectives |
| Esc | Pause menu (singleplayer) / options |

### 15.2 In vehicles (Pursuit)

| Input | Action |
|---|---|
| W / S | Accelerate / brake / reverse |
| A / D | Steer |
| Space | Handbrake (sharp turn, drift) |
| Shift | Nitro boost (if equipped, 2 uses) |
| Mouse + LMB | Gunner: aim and fire |
| R | Gunner: reload / Driver: deploy roadblock (police Driver only) |
| Q | Gunner: throw spike strip (police) / smoke (robbers) |
| E | Enter / exit vehicle |
| C | Camera: toggle chase-cam distance |

### 15.3 General

| Input | Action |
|---|---|
| M (in car) | Minimap zoom |
| T / Enter | Chat (multiplayer) |
| V | Push-to-talk (voice, Phase 2) |
| F1 | Help / controls overlay |

- **Controller support:** Phase 2. Phase 1 is keyboard + mouse only.
- **Key rebinding:** all keys rebindable in Options (Phase 1: via a simple remap screen; the defaults above are the shipped defaults).
- **Accessibility:** subtitles for all voice/barks (on by default), colourblind-safe laser colour option (red → magenta), aim assist off by default (singleplayer Easy only, optional).

---

## 16. Art Direction & Audio

### 16.1 Visual style — stylized low-poly

- **Geometry:** everything is built from Godot primitives (BoxMesh, CylinderMesh, PrismMesh) and simple `ArrayMesh` shapes, assembled into scenes. No imported models. Characters are low-poly humanoids (~300–600 triangles) with flat-shaded faces and simple capsule limbs.
- **Colour palette:** flat, saturated, slightly warm. Bank interior: cream walls, teal counters, brass vault door, red carpet runner. City: pastel building blocks (one colour per building), grey roads with white dashes, green park blocks. Police: navy blue + white. Thieves: dark grey + a coloured accent per player (Player 1 = orange, Player 2 = purple). Night heist lighting: cool blue moonlight + warm interior lamps.
- **Shading:** flat shading, no normal maps, no PBR. One directional light + a handful of point lights. Fog: light distance fog in the city for depth (cheap, and it hides the edge of the map).
- **Characters:** big round heads, thick outlines (via a second, slightly larger back-face mesh — the classic toon-outline trick, cheap on the mobile renderer), expressive faces drawn as flat geometry (eyes, eyebrows, mouth) that change with state (calm / alarmed / downed). The thieves' masks are simple flat shapes (domino mask / balaclava) in the player's accent colour.
- **UI:** clean, flat, dark panels with white text and the player's accent colour. No gradients, no stock photos. All icons are drawn as simple vector-style shapes in code.
- **No AI slop rule:** no generated images, no emoji in the UI, no template-looking assets. Every visual is deliberate and built in the project.

### 16.2 Audio

- **All audio is procedural or synthesized in-project** (Godot `AudioStreamGenerator` / simple sine/noise-based SFX, or short recorded placeholders replaced before release). No licensed music, no external SFX packs in Phase 1.
- **Sound list (Phase 1):** footsteps (soft thud, pitch varies by surface), lockpick clicks, drill whine (looping, pitch rises with the minigame needle), alarm (two-tone siren), gunshots (noise burst + low thump, different per weapon), car engine (looping, pitch by speed), tyre screech, crash (noise + low boom), cash register cha-ching, jail cell door clang, gavel bang, UI clicks.
- **Music:** none in Phase 1 except a low ambient drone in the Safehouse and a rising tension loop during Pursuit (both synthesized). Full soundtrack is Phase 3.
- **Voice:** no voice acting in Phase 1. All callouts are on-screen text barks ("Interceptor on our left!", "Guard down!", "Move, move!"). Narrator / voiceover is a later phase.

---

## 17. Technical Requirements

### 17.1 Architecture

| Layer | Decision |
|---|---|
| Engine | Godot 4.7.2-stable, GDScript |
| Renderer | `rendering_method="mobile"` |
| Networking | ENet (`ENetMultiplayerPeer`), authoritative server |
| Tick | 20 Hz server fixed tick (`Engine.physics_ticks_per_second = 20` for networked logic; rendering is decoupled) |
| State replication | Server holds the state machine (§4); clients receive state changes + snapshots at 20 Hz; client-side prediction for the local player's movement only, server reconciliation on mismatch |
| Persistence | `user://profile.json` (money, items, Heat, Rep, record); `user://settings.cfg` (controls, graphics, audio) |
| Scenes | One scene per state (Casing/City, Safehouse, Bank, Pursuit/City, Jail, Court UI) + shared autoloads (GameState, NetworkManager, Economy, AudioManager) |
| Physics | Godot Physics (default), 3D. Vehicles use `VehicleBody3D` with `VehicleWheel3D`; characters use `CharacterBody3D` |
| Navigation | `NavigationRegion3D` + `NavigationAgent3D` for bots on foot; hand-placed waypoint graph for cars |

### 17.2 Networking model (authoritative server, 20 Hz)

- The **server** is the only authority on: game state, player positions (validated), HP, money, Heat, vault progress, alarm state, vehicle damage, timers, and sentences.
- **Clients** send inputs (movement, aim, actions) at 20 Hz. The server simulates and sends back snapshots. Clients interpolate other players and predict only their own movement.
- **Anti-cheat (Phase 1, basic):** server-side speed/position validation (a client that moves faster than the max speed for 3 consecutive ticks is snapped back and flagged); money and Heat are never accepted from clients; the vault drill minigame result is validated against the server's own needle position.
- **Lag compensation:** hitscan shots use the shooter's view at fire time, re-simulated on the server with a 100 ms rewind buffer. (Phase 1: simple — server validates the shot against the target's position 100 ms ago; full rewind is Phase 2.)
- **Bandwidth:** target ≤ 32 kbps up / 64 kbps down per client at 20 Hz with 4 players + bots. Achieved by delta snapshots (only changed values) and by not replicating bot internals (only their positions/actions).

### 17.3 File & project structure (Phase 1)

```
heat-heist/
├── project.godot            # Godot 4.7.2, rendering_method="mobile"
├── docs/
│   └── GDD.md               # this document
├── src/
│   ├── autoload/            # GameState, NetworkManager, Economy, AudioManager
│   ├── states/              # Casing, Planning, Heist, Pursuit, Verdict, Jail, Safehouse
│   ├── player/              # Character controller, vehicle controller
│   ├── bots/                # Bot FSM, driving, aiming
│   ├── bank/                # Bank greybox scene, cameras, lasers, vault
│   ├── city/                # City greybox scene, roads, escape zone, roadblocks
│   ├── jail/                # Jail greybox scene
│   ├── ui/                  # HUD, menus, planning map, shop
│   └── economy/             # Shop data, prices, save/load
├── tests/
│   └── headless_sim.gd      # headless simulation test (see §18)
└── addons/
    └── godot_mcp/           # editor tooling (existing)
```

### 17.4 Determinism & testing

- The headless simulation (§18) must be deterministic given a fixed seed: same seed → same bot decisions → same outcome. This is how the server is tested without a GPU.
- All random numbers in gameplay go through a seeded `RandomNumberGenerator` owned by the server (never `randf()` directly in gameplay code).

---

## 18. Phase 1 Scope

**Phase 1 is the skeleton: a playable, testable, greybox game with no external assets.** It proves the loop, the networking, and the performance target. It is *not* the shipped game.

### 18.1 In scope

| # | Deliverable | Acceptance criteria |
|---|---|---|
| 1 | Godot 4.7.2 project, `rendering_method="mobile"`, Windows export | Project opens clean, exports a runnable `.exe` |
| 2 | Game state machine (§4) with all 7 states | Server can transition through a full loop: Casing → Planning → Heist → Pursuit → Verdict → Jail → Safehouse, with no dead ends |
| 3 | 4 slots + bot fill (§5, §13) | Singleplayer works with 1 human + 3 bots; any slot pickable |
| 4 | Greybox bank (lobby, teller hall, vault, basement, roof) | All rooms walkable, collisions correct, vault drill minigame playable |
| 5 | Greybox city district (8×8 blocks, roads, escape zone) | Cars can drive the full grid; escape zone triggers correctly |
| 6 | Casing phase with 0/3 weak points | All 3 weak points findable; each unlocks its planning option |
| 7 | Safehouse planning UI (map, entry choice, loadout) | Plan locks and spawns the crew at the chosen entry |
| 8 | Heat levels 1–2 fully implemented; levels 3–5 stubbed (data + UI, defences present but simplified) | Heat 1 (cameras) and Heat 2 (lasers) work; Heat 3–5 show correct UI and at least their headline defence (armoured doors / extra guards / SWAT van present) |
| 9 | Pursuit: Driver + Gunner, vehicle damage, roadblocks, escape/capture | A full pursuit can be won and lost by either side |
| 10 | Verdict + Jail (serve time, bail; escape attempt stubbed as one route — laundry vent) | A 10-year sentence = 10 min real time; bail works; one escape route works |
| 11 | Economy + shop (all Phase 1 items priced, buyable, saved) | Money persists across sessions in `profile.json` |
| 12 | ENet authoritative server, 20 Hz, LAN multiplayer (2–4 players) | Two machines on LAN can play a full loop; server rejects invalid state jumps |
| 13 | Headless simulation test | `godot --headless` runs a scripted full loop (bots only) and reports PASS/FAIL per state transition |
| 14 | Performance test on target hardware | 60 FPS @ 720p on Intel UHD / 16 GB in the bank and the city (measured, not estimated) |

### 18.2 Out of scope for Phase 1 (explicitly deferred)

- Steam integration (achievements, workshop, matchmaking) — Steamworks is Phase 2; Phase 1 uses direct IP / LAN.
- Internet matchmaking / dedicated servers — Phase 2.
- Controller support, voice chat — Phase 2.
- Civilians / hostages in the bank — Phase 2.
- Second bank, night/day variants, weather — Phase 2+.
- Full jail escape routes (yard fence, infirmary) — Phase 2 (one route in Phase 1).
- Helicopter support, loan-shark debt, stash points — Phase 2.
- Music / voice acting — Phase 3.
- Any external asset (model, texture, sound pack) — never; the project stays asset-free by design.

---

## 19. Roadmap — Later Phases

| Phase | Focus | Key additions |
|---|---|---|
| **1 — Skeleton** | Playable loop, greybox, headless sim | Everything in §18.1 |
| **2 — Online** | Steam + internet play | Steamworks (lobbies, achievements), dedicated server, host migration, matchmaking, controller support, voice chat, 2nd bank, civilians/hostages, all jail escape routes, stash points, loan shark |
| **3 — Content** | Depth & polish | 3rd bank, night/day + weather, full soundtrack + voice barks, character customisation, masks with gameplay effects, crew progression tree, seasonal Heat events |
| **4 — Live** | Retention | Weekly jobs (rotating bank + modifiers), leaderboards, replay system, community maps (greybox-only, keeping the no-external-asset rule) |

---

## 20. Open Questions

1. **Police progression in singleplayer:** when the human plays a cop slot, should the police budget be shared with the thief wallet or separate? (Current design: separate — see §12.3. To be validated in playtesting.)
2. **Jail as a shared space:** if both thieves are jailed, should they share one cell block (social) or separate blocks (lonelier, more tense)? Currently: shared.
3. **Heat 5 difficulty:** is SWAT + 2 interceptors + 3 roadblocks too hard for a first-time Heat 5 crew? Playtesting will decide whether Heat 5 needs a second bank option (an easier target at high Heat) — the "different bank" escape valve.
4. **Mask identification:** should masks have a gameplay effect (police identify a masked thief faster) or stay cosmetic? Phase 2 decision.
5. **Campaign length:** should there be a defined "win the campaign" (e.g. reach $100,000 banked, or survive Heat 5 three times), or is the game endless by design? Currently endless; a campaign goal is a Phase 3 addition if playtesters ask for one.

---

*End of GDD v1.0 — HEAT & HEIST.*
