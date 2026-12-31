# Verification record

Toolchain: official Luau 0.751 and Rojo 7.8.0 Linux releases.
 
| Check | Result |
| --- | --- |
| Engine-independent budget, validation and easing checks | PASS (123 assertions) |
| Core and core test Luau type analysis | PASS |
| Luau compilation (library, core, demo, core tests, integration tests) | PASS (5 files) |
| Rojo build, default.project.json | PASS |
| Rojo build, integration.project.json | PASS |
| Roblox Studio runtime integration, visuals, touch input | **Not run** |
| Mobile profiling or FPS measurement | **Not run** |

Repeat:

```sh
luau tests/core.spec.luau
luau-analyze src/BurnHeartVFX/Core.luau tests/core.spec.luau
luau-compile src/BurnHeartVFX/init.luau
rojo build default.project.json -o BurnHeartVFX-Demo.rbxlx
rojo build integration.project.json -o BurnHeartVFX-Integration.rbxlx
```

Open a generated place in Studio and Play, observing the Output panel. Do not publish a test place or connect to an existing production experience. Integration asserts manager lifecycle, budget rejections, effect cleanup, template integrity, flipbook validation and distance gate. Demo shows visual effects; see README for manual steps. No Studio or mobile engine test is yet claimed.
