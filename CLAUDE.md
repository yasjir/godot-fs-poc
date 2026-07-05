# CLAUDE.md — project guide for AI sessions

Guidance for future Claude Code sessions working in this repo. Read this first,
then [PLAN.md](PLAN.md) for the full roadmap.

## What this is
A **Frozen Synapse clone** built in **Godot** as a learning project. End goal for
the first phase: a **two-player hotseat** simultaneous-turn tactics game playable on
one laptop. Later phase: **LLM-based features** (LLM opponent, natural-language
orders, commentary) once the game is roughly playable.

## Who the user is
- 15+ years **Python & JavaScript** experience; **new to game dev / Godot.**
- Explain engine/game-dev concepts explicitly; skip generic programming basics.
- Wants to *learn* Godot, not just have code produced — favor clear, idiomatic
  GDScript and briefly explain the "why" of engine-specific choices.

## Locked decisions (see PLAN.md §1 for rationale)
- **Engine:** Godot **4.3 stable** (do not assume Godot 3.x APIs — they differ a lot).
- **Language:** **GDScript** (Python-like). Use static typing where reasonable.
- **Movement:** continuous / free 2D (authentic FS), **not** grid-based.
- **Art:** placeholder shapes drawn in code — no sprite/asset pipeline yet.
- **Multiplayer:** hotseat on one machine — no networking in phase one.

## Environment / how to run
- Godot app: `/Applications/Godot.app`
- Binary (CLI): `/Applications/Godot.app/Contents/MacOS/Godot`
- Version check: `/Applications/Godot.app/Contents/MacOS/Godot --version` → `4.3.stable...`
- Run project headless-ish from CLI once a `project.godot` exists:
  `/Applications/Godot.app/Contents/MacOS/Godot --path . ` (add `--headless` for no window,
  e.g. running tests). The user typically runs/plays from the Godot editor GUI.

## Architecture principles (non-negotiable — see PLAN.md §3)
1. **Deterministic simulation core.** A turn = `(map, orders) → result`. Same inputs
   must always produce the same output. Use a **fixed timestep** sim; avoid frame-rate
   dependence and unseeded randomness. Prefer *not* using Godot's built-in physics as
   the authoritative sim — use it only for rendering/queries. If determinism ever
   breaks, treat it as a top-priority bug: the whole plan/preview design depends on it.
2. **Separate simulation from presentation/input.** Sim logic should not read Godot
   input directly and should be unit-testable. Rendering just plays back sim results.
3. **Data-driven orders.** Orders are plain data (waypoints, aims). This is what lets
   an LLM later act as "just another player" emitting orders.

## Milestone status
Roadmap M0–M7 lives in PLAN.md §4. **M0 (project bootstrap) is DONE:** the folder is a
runnable Godot 4.3 project (`project.godot`) with a `game/Main.tscn` root `Node2D` +
`game/Main.gd` that draws a placeholder rectangle via `_draw()`. **Current target: M1
— movement skeleton** (two players draw paths, resolve simultaneously over a fixed ~5s
window, respect walls; no combat yet).

> **Update this section as milestones progress.** When starting/finishing a milestone,
> note it here so the next session knows where things stand.

## Conventions (fill in as they emerge)
- **Directory layout:** `game/` holds Godot scenes (`.tscn`) and their attached scripts
  (`.gd`) — the presentation/input layer. `sim/` (pure deterministic simulation core)
  and `test/` (GUT tests) are **not created yet**; add them in M1 when there's actual
  sim logic to house and test. Don't create empty dirs ahead of need (git won't track
  them anyway).
- **Main scene:** `res://game/Main.tscn` (set as `run/main_scene` in `project.godot`).
- **Rendering:** project uses the `gl_compatibility` renderer (portable, fine for 2D
  placeholder shapes).
- Consider **GUT** (Godot Unit Test) or built-in testing for the simulation core once
  `sim/` exists.

## Available tooling
- A **Claude skill/plugin for Godot** is installed and available in this environment
  (from the `cascade-code-languages-misc-2` plugin marketplace). Use it when it helps
  with Godot-specific work (scaffolding, GDScript, engine APIs) — check the available
  skills list at session start and invoke it via the Skill tool when relevant.

## Working agreement
- Keep milestones independently runnable; don't gold-plate early milestones.
- Prefer small, ordered, verifiable steps. When in doubt about scope, ask.
- Confirm before large refactors or introducing heavy dependencies.
