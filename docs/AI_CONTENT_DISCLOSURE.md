# AI-Generated Content Record (for Steam content survey)

Development of Tournament of Crows used an AI coding assistant (Claude, Anthropic) under the direction of Kasdan Studios.

**Pre-generated content (shipped in the game) created with AI assistance:**
- All GDScript source code (gameplay, AI opponents, UI, tools).
- All pixel art: produced by procedural drawing scripts written with AI assistance (`tools/generate_assets.gd`, `tools/generate_backgrounds.gd`). No image-generation models were used; every pixel comes from deterministic code.
- All sound effects and music: produced by a synthesis script written with AI assistance (`tools/generate_audio.gd`). No audio-generation models were used.
- In-game text (menus, announcer lines, CPU knight names), store copy and documentation drafted with AI assistance and reviewed by Kasdan Studios.

**Live-generated content:** none. The game makes no network calls and runs no AI models at runtime. CPU opponents are hand-written finite-state machines.

Suggested Steam disclosure: *"This game's code, pixel art (via procedural scripts), synthesized audio and text were created with the assistance of AI tools, under the direction and review of the developer. No AI content is generated during gameplay."*
