# BurnHeart VFX Toolkit

![Illustrated overview of rings, pulses, particles, flipbooks and allocation limits](docs/images/toolkit-overview.svg)

**Make attacks, spells and interactions feel responsive in Roblox without writing a new effect system for every ability.** A small dependency-free Luau library for client-side visuals, independent of any BurnHeartGames game.

| Build this | Use |
| --- | --- |
| Ground circles, attack warnings, shockwaves | Procedural expanding ring |
| Magical flashes, hits, healing or pickup feedback | Neon pulse |
| Sparks, dust, impact particles | Burst from your own ParticleEmitter |
| Animated fire, smoke, magic textures | Sprite sheet flipbook configuration |
| Control effect cost on busy scenes | Capacity limits, distance culling, cancellation and cleanup |

The library handles visuals only: your game still decides when and where an effect happens. No combat, inventory, or networking code is included.

[Try the demo](#install) · [Read the API](#api) · [Testing status](#verification)

*The illustration shows the supported effect concepts. It is not captured Roblox gameplay.*

**Status: v0.1.0 development preview.** The pure Luau core has tests. Studio and mobile performance need real-device validation; see Verification below. This is not a combat framework.

## Install

**Rojo:** open a new test place and use an existing Rojo 7 installation. Run `rojo serve` from the repository and connect Studio. The supplied `default.project.json` maps the toolkit into ReplicatedStorage and the demo into StarterPlayerScripts. It also maps a test floor and spawn into Workspace; use the provided projects only in disposable test places. Play (F5) rather than Run.

**Without Rojo:** create a ModuleScript named `BurnHeartVFX` under ReplicatedStorage; paste `src/BurnHeartVFX/init.luau`. Create a child ModuleScript named `Core`, paste `src/BurnHeartVFX/Core.luau`. Put the demo in a LocalScript in StarterPlayerScripts.

Press **R** (or the mobile **Cast** button) for ring + pulse + burst; **T** to check overload and cleanup; **X** to destroy the manager. Start a fresh Play session to repeat after X.

## Quick start

In a LocalScript:

```lua
local VFX = require(game:GetService("ReplicatedStorage"):WaitForChild("BurnHeartVFX"))
local manager = VFX.new({
    maxEffects = 24, maxParts = 96, maxParticles = 256,
    maxDistance = 200,
})
local transform = CFrame.new(0, 4, 0)
manager:ring(transform, {endRadius = 8, duration = 0.45, segments = 12,
    color = Color3.fromRGB(70, 255, 160)})
local handle, reason = manager:pulse(transform, {endRadius = 3})
if not handle then print("Effect skipped:", reason) end
-- Optional: handle.cancel(); manager:destroy() during scene teardown.
```

## API

| API | Behavior |
| --- | --- |
| `VFX.new(options?)` | Creates client-local effect manager. Parent must be Workspace or descendant. |
| `manager:ring(cframe, options?)` | Polygon ring in CFrame's local XZ plane; radius in studs, 8–32 segments (default 16). Width 0.15 by default. |
| `manager:pulse(cframe, options?)` | Expanding neon sphere, radius in studs. |
| `manager:burst(cframe, template, count?)` | Clone a trusted ParticleEmitter template (no mutation), disable continuous emission, call Emit. |
| `VFX.configureFlipbook(emitter, options)` | Validate the atlas grid, mode and FPS then configure a caller-owned emitter. |
| `manager:stats()` | Snapshot active effects, allocated Parts, reserved particle count. |
| `manager:destroy()` | Idempotently remove effects and disconnect update loop. |

Ring/pulse options: `startRadius`, `endRadius`, `duration` (seconds), `opacity` (0–1), `color` (Color3); ring also accepts `segments`, `width`. Invalid inputs raise before creating effects; overloaded, distant or destroyed managers return `nil, reason` rather than allocating new instances. Successful calls return a handle with `cancel()` and `isAlive()`. Duration is 0.05–10s for procedural effects. Burst count is 1–512; lifetime including positive TimeScale is capped at 19.75s. Budget limits are configurable per manager; share one per client.

## Sprite-sheet flipbooks

Upload a texture you own, assign it to your ParticleEmitter, then:

```lua
VFX.configureFlipbook(emitter, {grid = 4, mode = "OneShot", fps = 24})
```

Supports grids 2×2, 4×4 and 8×8; modes OneShot, Loop and PingPong; FPS 1–60. OneShot's engine timing is determined from the particle lifetime and frame count (not FPS). No textures are distributed. Roblox may impose storage, size and sampling constraints; see the [ParticleEmitter API](https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter) and [particle emitter guide](https://create.roblox.com/docs/effects/particle-emitters).

## Safety & performance

- No RemoteEvents, hit tests, damage, player data, or economy. Keep outcomes server-authoritative; call only cosmetics here after a validated game event.
- Parts are anchored; collisions, touch, query and shadows are disabled. The manager never owns gameplay geometry.
- A single Heartbeat connection per active manager; no per-particle tick, no new Parts during animation.
- Distance gate is based on the current camera at spawn; 0 disables it. Missing camera bypasses distance checks.
- Reject effects that exceed the budget rather than silently deleting unrelated effects.
- Particle reservations count requested particles conservatively, not engine-enforced GPU particle counts. Engine suppression/rendering may differ by device. Template descendants are removed from the clone; the original is untouched.
- Call destroy when unloading. No automatic manager recreation. Scene destruction outside the manager should not be used in place of destroy.

## Verification

Verified locally with the official Luau 0.751 CLI: 123 test assertions passed; the pure core and tests passed type analysis; all five Luau files compiled. Both standalone place projects built with Rojo 7.8.0. Engine execution and mobile profiling are still pending.

Run the engine-independent tests from the repo root with the official Luau CLI:

```sh
luau tests/core.spec.luau
```

For automated engine assertions, run `rojo serve integration.project.json` in a separate empty place and Play; look for **BurnHeartVFX integration PASS** in Output. The integration test has not been run in Studio yet.

To verify visually in Studio: use a fresh test place, Play, check R shows all three effects and leaves no collision; T should reserve no more than 64 parts and print Cleanup OK after 2s (avoid pressing R/T until complete); X should zero counts; repeat with a near/far camera. Verify on target mobile devices before shipping. No performance figures or compatibility claims are made without a playtest.

## License

MIT. See [LICENSE](LICENSE). The Roblox engine and your own textures remain separate. Contributions and issues are welcome; see [CONTRIBUTING](CONTRIBUTING.md).
