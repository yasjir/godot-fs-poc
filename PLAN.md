# Frozen Synapse Clone — High-Level Plan

> Goal: build a Frozen Synapse–style simultaneous-turn tactics game in Godot,
> from an empty folder to a **two-player hotseat game playable on one laptop**.
> Secondary goal: learn Godot along the way, then add LLM-based features once
> the game is roughly playable.

---

## 1. Locked decisions

| Decision | Choice | Why |
|---|---|---|
| Engine | **Godot 4.3 stable** (already installed) | Free, great 2D, Python-like scripting |
| Language | **GDScript** | Syntax close to Python; best docs & editor integration for learning |
| Movement | **Continuous / free 2D** (authentic FS) | Faithful to the real game; the interesting challenge |
| Art | **Placeholder shapes** (drawn in code) | Zero asset pipeline; 100% focus on mechanics |
| First milestone | **Movement skeleton only** | Prove the hardest mechanic (simultaneous plan → resolve) in isolation |
| Multiplayer (v1) | **Hotseat** on one machine | No networking complexity; two players share keyboard/mouse |

**Author background:** 15+ yrs Python/JS, **0 game-dev experience.** Plan assumes
strong programming fundamentals but introduces game/engine concepts explicitly.

---

## 2. What we are actually cloning (mechanics primer)

Frozen Synapse's core loop:

1. **Planning phase (untimed):** Each player draws orders for their units — a path
   made of waypoints, plus optional commands at waypoints (aim here, wait N sec,
   duck behind cover, etc.). Planning is *simultaneous* — you don't see the enemy's
   orders.
2. **Preview / simulation:** You can replay a **~5-second turn** to see what *would*
   happen given the current orders. You can plant "ghost" guesses of enemy moves to
   test against. Nothing is committed yet.
3. **Commit:** Both players lock in orders.
4. **Resolution:** Both plans run **at the same time** over the 5-second window;
   units move, spot each other, and shoot. Outcome is deterministic given the orders.
5. Repeat until a win condition (e.g. one side eliminated / objective taken).

**The three hard pillars** (in rough order of difficulty):
- **A. Deterministic simultaneous simulation** of a fixed time window.
- **B. Line-of-sight + shooting** (who can see/hit whom, when).
- **C. Planning UX** — drawing paths, previewing, editing, committing.

This plan front-loads **A**, because everything else hangs off a trustworthy sim.

---

## 3. Architecture (the shape we're aiming for)

Keep game logic **separate from rendering/input** so the simulation is testable and
deterministic. Rough layering:

```
┌─────────────────────────────────────────────┐
│ Presentation (Godot nodes, drawing, input)   │  ← placeholder shapes, mouse/keyboard
├─────────────────────────────────────────────┤
│ Game flow / turn state machine               │  ← planning → preview → commit → resolve
├─────────────────────────────────────────────┤
│ Simulation core (pure, deterministic)        │  ← the 5-second tick engine
│   - units, orders/waypoints, movement        │
│   - line-of-sight, weapons, collision        │
├─────────────────────────────────────────────┤
│ Level / map model (walls, spawns)            │
└─────────────────────────────────────────────┘
```

Guiding principles:
- **Determinism:** the sim advances in **fixed timesteps** (60 logic ticks per
  second → 300 per 5s turn). Same orders + same map ⇒ same result, every time. Avoid frame-rate- or
  float-drift-dependent logic; no randomness (or a seeded RNG only).
- **Data-driven turns:** a turn = `(map, list_of_orders)` → `simulation_result`
  (positions over time, shots fired, deaths). Rendering just plays back the result.
- **Sim has no knowledge of Godot input.** This makes it unit-testable and later
  reusable for LLM features (an AI produces `orders`, same as a human).

---

## 4. Milestone roadmap

Each milestone is a **playable/verifiable checkpoint**, ordered so you always have
something that runs. We'll later split each into concrete iterations/tasks.

### M0 — Project bootstrap  *(day 1)*
- Godot 4.3 already installed at `/Applications/Godot.app`; open this folder as a project.
- Set up a 2D scene, a git repo, `.gitignore` for Godot.
- Draw one colored rectangle on screen via `_draw()`. Run it.
- **Done when:** a window opens showing a shape you control the color/position of.
- *Learning:* nodes, scenes, the main loop, `_process` vs `_physics_process`, `_draw`.

### M1 — Movement skeleton  *(CODE-COMPLETE — awaiting hotseat playtest)*
The chosen first milestone. No combat. Implemented: deterministic `sim/` core
(`Simulation.run` over a fixed 60-tick/s, 5s window, stop-at-wall collision),
`game/Main.gd` planning→resolve state machine with interpolated playback, and GdUnit4
tests in `test/` (determinism + movement + wall-stop).
- Map model: a rectangle arena with a few wall segments (hard-coded data).
- Two units (colored circles), one per player.
- **Planning:** click to lay down waypoints for the active unit → a path.
- **Simultaneous resolution:** press "Go" → both units traverse their paths over a
  fixed ~5s window, advancing in **fixed ticks**, at the same time.
- Units move at constant speed; stop at path end; basic wall collision (don't walk
  through walls — start simple: block movement / slide).
- Hotseat handoff: Player 1 plans, then Player 2 plans, then resolve.
- **Done when:** two players can each draw paths and watch both units move
  simultaneously and deterministically, respecting walls.
- *Learning:* vectors, input handling, custom drawing, a simple state machine, fixed
  timestep simulation.

### M2 — Turn loop & preview
- Formalize the **turn state machine:** `P1 Plan → P2 Plan → Preview → Commit → Resolve → repeat`.
- **Preview:** replay the current orders without committing; let players re-edit paths
  and preview again (scrub / replay the 5s).
- Edit affordances: select a unit, redraw/adjust its path, delete waypoints.
- **Done when:** you can iterate on plans with preview before committing a turn.
- *Learning:* separating "simulate" from "commit," UI state, replay/scrubbing.

### M3 — Line of sight & vision
- Compute per-unit **field of view** against walls (raycast / visibility polygon).
- Fog: a unit only "knows" enemies it can see during the sim.
- Visualize LoS (cones / shaded visible area) with placeholder rendering.
- **Done when:** units can/can't see each other based on walls, shown on screen.
- *Learning:* 2D raycasting, Godot physics queries or hand-rolled segment intersection.

### M4 — Shooting & combat
- Units carry a weapon (start with one type, e.g. a rifle).
- During resolution: when a unit sees an enemy **and** is aimed appropriately, it
  fires; model time-to-aim, fire rate, hit/kill. Keep it deterministic.
- Death removes a unit from the sim.
- Aim orders at waypoints ("face this direction / point").
- **Done when:** units shoot and kill each other during simultaneous resolution.
- *Learning:* combining LoS + timing + state in the tick loop; combat tuning.

### M5 — Win conditions & full hotseat game
- Win condition (start with **elimination**; optionally add an objective later).
- Match flow: turn counter, victory/defeat screen, "new game" / restart.
- Clean hotseat handoff UI ("Pass to Player 2", hide the other player's secret plan).
- **Done when:** two people can sit at one laptop and play a full match to a result.
- 🎯 **This is the "playable hotseat" target the whole plan builds toward.**

### M6 — Feel & content pass (optional polish before LLM work)
- More units per side; unit selection UX; basic HUD.
- A couple of weapon types (e.g. shotgun/short-range vs rifle) and simple cover.
- Hand-authored maps (a tiny level format) + a few playable maps.
- Sound/juice optional. Keep art as shapes unless you *want* the sprite detour.
- **Done when:** matches feel tactically interesting, not just technically working.

### M7+ — LLM features  *(after "more or less playable")*
High level only for now — we'll scope properly once M5 is done. Because the sim
consumes plain `orders` data, an LLM is "just another player." Candidate ideas:
- **LLM opponent:** feed it the visible game state as structured text; it returns
  orders (waypoints + aims) in a strict schema; the sim runs them. Start with a
  single-unit toy problem.
- **Natural-language commands:** "flank left and cover the door" → generated orders.
- **Post-turn commentary / coaching:** narrate what happened, suggest better plans.
- **Procedural map/scenario generation** with an LLM.
- Design note: the sim being deterministic + data-driven is what makes all of this
  tractable. Keep a clean `state → orders` interface.
  *(Use current Claude models via the Anthropic API for these; scope in its own plan.)*

---

## 5. Definition of "playable hotseat" (acceptance for the primary goal)

- [ ] Two players, one laptop, take turns planning secretly.
- [ ] Simultaneous 5-second resolution that is deterministic.
- [ ] Movement respects walls; line-of-sight matters.
- [ ] Units can shoot and be killed.
- [ ] A clear win/lose condition ends the match; you can start a new one.
- [ ] Plan-preview-before-commit exists (the FS "test your plan" feel).

---

## 6. Godot concepts you'll pick up, by milestone

- **M0–M1:** Scenes & nodes, `Node2D`, the main loop, `_process`/`_physics_process`,
  `_draw()` custom rendering, `Input`/`InputEvent`, `Vector2`, signals.
- **M2:** Scene/UI structure, simple state machines, Control nodes for UI.
- **M3:** Raycasting / `PhysicsDirectSpaceState2D` or manual segment math, occlusion.
- **M4:** Timers/ticks, resources (`Resource`) for data (weapons, units).
- **M5:** Scene transitions, game state persistence within a session.
- Throughout: GDScript typing, project organization, and **GdUnit4** (the framework
  this project settled on — see CLAUDE.md) for unit-testing the simulation core.

---

## 7. Key risks & how the plan mitigates them

- **Non-determinism creep** (floats, frame timing, physics engine variance) → use a
  fixed-timestep integer/seeded sim; consider *not* using Godot's built-in physics for
  the authoritative sim, only for rendering/queries. Test: same input ⇒ same output.
- **Scope explosion** → milestones are independently playable; stop-and-ship at M5.
- **Continuous movement + collision is fiddly** → start with simple circle-vs-segment
  collision and "stop at wall"; refine later. Don't gold-plate M1.
- **Learning curve** → M0/M1 deliberately tiny to build engine fluency before combat.

---

## 8. Immediate next steps

1. ~~Install Godot~~ — done: **Godot 4.3 stable** at `/Applications/Godot.app`.
2. ~~Turn this folder into a Godot project + git repo~~ — done (M0).
3. ~~Build **M1** (movement skeleton)~~ — code-complete; **hotseat playtest to sign off.**
4. Then split **M2** (turn loop & preview) into concrete iteration tasks.

> Next up: playtest M1 in the Godot editor, then plan M2.
