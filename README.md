# Union s&box Characters

Initial scaffold for character identity and character lifecycle in Union-RP.

## Status

No character gameplay or persistence is implemented yet. This repository is only a module boundary and manifest scaffold.

## Integration

- Add-on id: `union_characters`.
- Target gamemode: `unionrp`.
- Framework dependency: `union_framework` API `0.1.x`.
- Namespace: `UnionFramework.Characters`.
- Keep account identity, character identity, and character-owned state distinct.
- Character creation and selection requests must be validated on the server.
