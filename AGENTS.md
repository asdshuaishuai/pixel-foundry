# Memory

## Project Overview

See @README.md for project overview and @package.json for available npm/pnpm commands for this project.

## Code Style Guidelines

- Use descriptive variable names
- Follow existing patterns in the codebase
- Extract complex conditions into meaningful boolean variables

## Architecture Notes

- `.pxs` is the only public creation/rendering DSL. The `pixel-foundry` package exposes only `loadPixelFoundry`, `pf.version`, and `pf.dsl`.
- `pixel-foundry-wasm` is the raw/internal ABI package for benchmarks, contracts, and advanced hosts; it is not the recommended application API.
- Public Indexed Art uses a closed typed `art` asset composed into an ordinary 2D `entity art=<name>`; raw `pf_art_*` remains an internal regression/benchmark oracle, and public `pf.dsl` is unchanged.
- The demo is one `.pxs`-driven gallery with 73 unique cards from a flat manifest. Lazy loading keeps at most 24 scenes active and destroys offscreen or filtered cards while preserving VFX gallery/inspector links.
- Keep every MoonBit `.mbt` file at or below 500 lines. Prefer small typed modules over large facades or arbitrary script/function-pointer extension points.

## Common Workflows

- `npm run build` refreshes the same WASM artifact in both npm packages.
- `npm run verify` runs engine tests, package/API/docs gates, `demo:contract` / `demo:check`, smoke, preflight, `.pxs` manifest acceptance, the compositional `art:accept` gate, VFX contracts, and JS tests.
- `npm run demo` serves the unified demo at `http://127.0.0.1:8898/demo/index.html`.
