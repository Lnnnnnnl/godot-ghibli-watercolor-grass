# Contributing to Godot Ghibli Watercolor Grass

Thank you for your interest in improving **godot-ghibli-watercolor-grass**!

## Ways to Contribute

- **Bug Reports**: Open a bug report using our issue template with your Godot 4.x version, renderer (`Forward Mobile` / `Forward+` / `Compatibility`), GPU, and a screenshot if visual.
- **New Biomes & Palettes**: Submit new color presets (e.g., cherry blossom, savanna, twilight) for `generate_anime_grass_textures.ps1`.
- **Shader & Performance Benchmarks**: Share mobile/integrated-GPU FPS & draw-call benchmarks or shader optimizations while keeping `wind_grass_wave.gdshader` strictly **`<= 4,096 B`** with **zero** `DEPTH_TEXTURE`, `SCREEN_TEXTURE`, or `fbm` loops.
- **Documentation & Translations**: Help clarify terrain sync recipes or add integration examples (e.g., Terrain3D, HTerrain, custom GDScript heightmaps).

## Pull Request Guidelines

1. Keep `skills/godot-ghibli-watercolor-grass/resources/shaders/wind_grass_wave.gdshader` under **4,096 bytes** and free of forbidden mobile stalls (`DEPTH_TEXTURE`, `SCREEN_TEXTURE`, `fbm`).
2. Never commit personal paths, API keys, `.godot/` caches, or third-party copyrighted assets.
3. Update both `README.md` and `README_CN.md` when adding user-facing parameters or biomes.
