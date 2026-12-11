# HEAT & HEIST

**A stylized low-poly 3D heist game — multiplayer and single-player — built with Godot 4.**

Plan the job. Hit the bank. Outrun the law. Or do the time.

HEAT & HEIST is a 4-player asymmetric heist game: two robbers against two cops, played out across a full criminal arc — casing the bank, planning in the safehouse, executing the heist, escaping in a high-speed pursuit, and facing the verdict. Empty slots are filled by AI bots, so every match runs with a full crew whether you play alone or with friends.

> **Status:** Phase 1 skeleton — core systems, network architecture, and headless simulation are in place. The repository link will be added here once the project is published.

---

## Table of Contents

- [The Pitch](#the-pitch)
- [Features](#features)
- [The Game Loop](#the-game-loop)
- [Architecture](#architecture)
- [Project Layout](#project-layout)
- [Requirements](#requirements)
- [Quick Start](#quick-start)
- [Controls](#controls)
- [Running the Headless Simulation](#running-the-headless-simulation)
- [MCP Bridge Protocol](#mcp-bridge-protocol)
- [Roadmap](#roadmap)
- [Contributing](#contributing)
- [License](#license)

---

## The Pitch

Most heist games give you the robbery. HEAT & HEIST gives you the whole job.

You start in the shadows, casing a bank without a mask on — looking for weak points: a sewer grate, a ventilation shaft, a night guard who clocks off early. What you find shapes the plan you draw up back at the safehouse. The heist itself is a two-person operation: one drives, one handles the gun. And when the alarm goes up, the getaway is a second two-person operation — the cops have a driver and a gunner of their own.

Every job you pull raises the **Heat**. The more heat, the harder the police push back: more cameras, laser grids, armored doors, and eventually SWAT. Get caught and you face the verdict — up to **10 minutes of real jail time**. Escape, and the take buys better cars and better guns for the next job.

Play it with friends, or play it alone: AI bots fill any empty slot, on either side of the law.

## Features

- **4-player asymmetric multiplayer** — 2 robbers vs. 2 cops, with distinct roles:
  - `Robber_Driver` — drives the getaway car
  - `Robber_Gunner` — covers the crew and the loot
  - `Cop_Driver` — runs the pursuit
  - `Cop_Gunner` — takes the shot
- **AI bots fill empty slots** — full 4-player matches in single-player, or a mixed crew online.
- **Full heist arc** — casing, planning, heist, pursuit, verdict/jail, safehouse. Not just the robbery.
- **Casing system** — scout the bank unmasked and find up to 3 weak points (sewer, ventilation, night guard shift). What you find changes the plan.
- **Heat system (levels 1–5)** — every completed job raises the heat. Higher heat means stronger security: cameras, lasers, armored doors, SWAT.
- **Economy** — successful escapes pay out; spend the take on cars and weapons for the next job.
- **Jail system** — caught players serve real time, capped at 10 minutes, then return to the safehouse.
- **Authoritative server** — ENet, 20 Hz tick. The server is the source of truth; clients render and predict.
- **Low-poly stylized 3D** — built for modest hardware: targets Intel UHD Graphics laptops with 16 GB RAM.
- **Headless simulation** — the full game loop runs without a GPU, so systems can be tested and balanced on any machine.
- **MCP bridge** — drive the editor and the running game from an AI agent over a local TCP/JSON protocol.

## The Game Loop

```
Casing ──► Planning ──► Heist ──► Pursuit ──► Verdict / Jail ──► Safehouse
  ▲                                                              │
  └────────────────────── next job ──────────────────────────────┘
```

| Phase | What happens |
|---|---|
| **Casing** | Scout the bank unmasked. Find 0–3 weak points: sewer, ventilation, night guard shift. |
| **Planning** | At the safehouse, turn what you found into a plan: entry point, roles, escape route. |
| **Heist** | Execute the plan inside the bank. Grab the loot, stay ahead of the alarm. |
| **Pursuit** | Getaway chase — robber driver + gunner vs. cop driver + gunner. |
| **Verdict / Jail** | Caught? Serve real time in jail (max 10 min). Escaped? Keep the take. |
| **Safehouse** | Spend the payout on cars and weapons. Heat rises. Plan the next job. |

**Heat levels 1–5** persist between jobs. Each successful heist raises the heat, and each level upgrades bank security — more cameras, laser grids, armored doors, and at the top end, SWAT. High heat means bigger payouts and much harder escapes.

## Architecture

Text diagram of the runtime architecture. The authoritative server owns all simulation state; clients are thin renderers with input prediction. AI bots run server-side and occupy any unfilled player slot.

```
                          ┌───────────────────────────────┐
                          │   Godot Editor (Windows)      │
                          │   start_bridge.bat            │
                          │   editor + cloudflared tunnel │
                          └──────────────┬────────────────┘
                                         │ TCP :8765
                                         ▼
┌──────────────┐   ENet (20 Hz tick)   ┌──────────────────────────────────┐
│  Client 1    │ ◄──────────────────►  │  Authoritative Server          │
│  (Godot)     │                       │  authoritative_server.gd       │
│  render +    │   ENet (20 Hz tick)   │    ├─ game_state_machine.gd   │
│  input       │ ◄──────────────────►  │    ├─ player_slots.gd         │
└──────────────┘                       │    ├─ ai_bot.gd (bots)       │
┌──────────────┐   ENet (20 Hz tick)   │    ├─ casing_system.gd      │
│  Client 2    │ ◄──────────────────►  │    ├─ heat_system.gd        │
│  (Godot)     │                       │    ├─ pursuit_system.gd     │
└──────────────┘                       │    ├─ jail_system.gd        │
┌──────────────┐   ENet (20 Hz tick)   │    ├─ economy.gd            │
│  Client 3/4  │ ◄──────────────────►  │    └─ network_manager.gd    │
│  or AI bots  │                       └──────────────┬───────────────┘
└──────────────┘                                      │
                                        headless sim  ▼
                                  ┌───────────────────────────────┐
                                  │  tests/headless_sim.gd        │
                                  │  2 full cycles, 4 AI bots,    │
                                  │  no GPU required              │
                                  └───────────────────────────────┘

  MCP bridge: addons/godot_mcp/ — newline-delimited JSON over TCP :8765
  (see "MCP Bridge Protocol" below)
```

**Design decisions**

- **Authoritative server, 20 Hz tick.** Clients never decide outcomes. The server simulates casing, heat, pursuit, jail, and economy; clients send inputs and render state snapshots.
- **Fixed player slots.** Four slots — `Robber_Driver`, `Robber_Gunner`, `Cop_Driver`, `Cop_Gunner` — defined in `player_slots.gd`. Any slot without a human player is filled by an AI bot (`ai_bot.gd`), so the game is playable 1–4 players.
- **State machine.** `game_state_machine.gd` owns the phase transitions: Casing → Planning → Heist → Pursuit → Verdict/Jail → Safehouse.
- **`rendering_method="mobile"`.** The project targets the mobile renderer in `project.godot` so it runs on Intel UHD Graphics laptops with 16 GB RAM. No high-end GPU required.
- **Headless-first testing.** Game logic is exercised without rendering via `tests/headless_sim.gd`, so the full loop can be verified on a server or CI runner.

## Project Layout

```
heat-heist/
├── project.godot                  # Godot 4.7.2-stable, rendering_method="mobile"
├── README.md                      # this file
├── start_bridge.bat               # Windows one-click: editor + cloudflared tunnel
├── docs/
│   └── GDD.md                     # Game Design Document
├── addons/
│   └── godot_mcp/                 # MCP bridge — TCP :8765, newline-delimited JSON
├── src/
│   ├── main.tscn                  # entry scene
│   ├── main.gd                    # entry point / bootstrap
│   ├── game_state_machine.gd      # phase transitions (Casing → … → Safehouse)
│   ├── authoritative_server.gd    # ENet server, 20 Hz tick, source of truth
│   ├── network_manager.gd         # connection, slots, snapshots
│   ├── ai_bot.gd                  # bots that fill empty player slots
│   ├── economy.gd                 # payouts, cars, weapons
│   ├── heat_system.gd             # heat levels 1–5, security escalation
│   ├── casing_system.gd           # 0/3 weak points: sewer, ventilation, guard shift
│   ├── pursuit_system.gd          # getaway chase, driver + gunner both sides
│   ├── jail_system.gd             # verdict, jail time (max 10 min real time)
│   ├── player_slots.gd            # Robber_Driver / Robber_Gunner /
│   │                              #   Cop_Driver / Cop_Gunner
│   ├── bank_level.tscn            # bank interior — heist scene
│   ├── safehouse_level.tscn       # safehouse — planning & spending
│   └── chase_level.tscn           # streets — pursuit scene
└── tests/
    ├── run_headless_sim.sh        # runs the headless simulation
    └── headless_sim.gd            # 2 full game cycles, 4 AI bots, headless
```

## Requirements

| Requirement | Notes |
|---|---|
| Godot **4.7.2-stable** | Linux binary at `~/tools/godot/godot` (x86_64). Windows: any 4.7.2-stable editor build. |
| RAM | 16 GB recommended; the mobile renderer keeps the GPU bar low. |
| GPU | Intel UHD Graphics or better. No discrete GPU required. |
| OS | Linux (headless sim + server) or Windows (editor + bridge). |
| Optional | `cloudflared` — only needed for the remote MCP tunnel in `start_bridge.bat`. |

## Quick Start

### Linux — headless server / simulation

```bash
# 1. Verify the Godot binary
~/tools/godot/godot --version
# expected: 4.7.2-stable

# 2. Run the headless simulation (2 full game cycles, 4 AI bots)
cd ~/workspace/heat-heist
bash tests/run_headless_sim.sh

# 3. Or launch the game headless directly
~/tools/godot/godot --headless --path ~/workspace/heat-heist src/main.tscn
```

### Windows — editor + MCP bridge

```bat
REM One click — starts the Godot editor and the cloudflared tunnel
REM to localhost:8765 so the MCP bridge is reachable remotely.
start_bridge.bat
```

Then open the project in the Godot editor, press **F5** (or the Play button) to run `src/main.tscn`.

### Joining a game

1. Start the server (headless or from the editor).
2. Clients connect over ENet; the server assigns the first free slot.
3. Unfilled slots are taken by AI bots automatically — a game starts with any number of human players, 1–4.

## Controls

Default bindings (rebindable in the Godot input map):

| Action | Key |
|---|---|
| Move | `W` `A` `S` `D` |
| Sprint | `Shift` |
| Interact / pick up loot | `E` |
| Use item / tool | `F` |
| Fire weapon (gunner) | Left mouse button |
| Aim | Right mouse button |
| Reload | `R` |
| Enter / exit vehicle (driver) | `E` near a vehicle |
| Handbrake (driver) | `Space` |
| Switch camera / look behind | `C` |
| Pause / menu | `Esc` |

> Controls are placeholders in the Phase 1 skeleton and will be finalized with the first playable build. The authoritative input set is defined by `network_manager.gd` and `player_slots.gd`.

## Running the Headless Simulation

The headless sim exercises the whole game loop without a GPU — two complete cycles (Casing → Planning → Heist → Pursuit → Verdict/Jail → Safehouse) with four AI bots filling every slot.

```bash
cd ~/workspace/heat-heist
bash tests/run_headless_sim.sh
```

What it runs:

- `tests/headless_sim.gd` — drives the state machine through 2 full cycles
- 4 AI bots (`src/ai_bot.gd`), one per slot
- No rendering, no window — suitable for CI and low-end machines

Expected result: both cycles complete and the sim exits cleanly, printing the phase transitions, heat changes, payouts, and jail outcomes for each cycle. If a cycle stalls or an assertion fails, the sim exits non-zero — treat that as a failing test.

## MCP Bridge Protocol

`addons/godot_mcp/` exposes the editor and the running game to an AI agent over a local TCP connection. This is how automated tooling inspects scenes, drives the state machine, and runs checks without a human at the keyboard.

- **Transport:** TCP, `localhost:8765` (see `start_bridge.bat` for the remote tunnel setup)
- **Framing:** newline-delimited JSON — one JSON object per line, request and response
- **Direction:** the agent sends a JSON request object per line; the bridge replies with one JSON response object per line

Request shape:

```json
{ "method": "scene.get_tree", "params": { "scene": "src/main.tscn" }, "id": 1 }
```

Response shape:

```json
{ "result": { "...": "..." }, "id": 1 }
```

Errors are returned as `{ "error": { "code": 0, "message": "..." }, "id": 1 }`.

> The full method list (scene inspection, node edits, running the headless sim, reading game state) is defined by the bridge implementation in `addons/godot_mcp/`. See `docs/GDD.md` for how the bridge fits into the development workflow.

## Roadmap

### Phase 1 — Skeleton (current)

- [x] Project scaffold — Godot 4.7.2-stable, `rendering_method="mobile"`
- [x] Game state machine: Casing → Planning → Heist → Pursuit → Verdict/Jail → Safehouse
- [x] Authoritative ENet server, 20 Hz tick
- [x] Four player slots with AI bots filling empty ones
- [x] Core systems: casing (0/3 weak points), heat (1–5), economy, pursuit, jail (max 10 min)
- [x] Three levels: bank, safehouse, chase
- [x] Headless simulation: 2 full cycles, 4 AI bots
- [x] MCP bridge (`addons/godot_mcp/`, TCP :8765) + Windows one-click `start_bridge.bat`
- [x] Game Design Document (`docs/GDD.md`)

### Phase 2 — Playable

- [ ] Low-poly bank, safehouse, and street environments with real art pass
- [ ] Character controllers: on-foot movement, driving, gunner aiming
- [ ] Heist mechanics: loot pickup, alarm, vault, guard AI
- [ ] Pursuit mechanics: vehicle physics, police AI, roadblocks
- [ ] Heat-driven security escalation wired into the bank level
- [ ] UI: HUD, planning board, verdict screen, safehouse shop
- [ ] Sound: footsteps, alarms, sirens, getaway engine

### Phase 3 — Multiplayer polish

- [ ] Client prediction and reconciliation tuning
- [ ] Lobby, matchmaking, and reconnect
- [ ] Bot difficulty levels and cop/robber bot personalities
- [ ] Dedicated server packaging and deployment guide

### Phase 4 — Release

- [ ] Steam page, trailer, playtesting
- [ ] Balance pass on economy, heat, and jail time
- [ ] Localization

## Contributing

Contributions are welcome. The project is early, so the fastest way to help is:

1. Read `docs/GDD.md` — it is the source of truth for design decisions.
2. Run the headless sim (`bash tests/run_headless_sim.sh`) and make sure it passes before and after your change.
3. Keep the mobile renderer target: no feature should require a discrete GPU.
4. Keep the server authoritative: gameplay decisions belong in the server systems, never in client code.
5. Open a pull request with a short description of what changed and what you tested.

## License

MIT — project code is released under the MIT License. See `LICENSE` (to be added with the public repository).

---

*HEAT & HEIST — plan the job, hit the bank, outrun the law.*
