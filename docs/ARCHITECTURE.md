# Architecture

## Layers

| Folder | Holds | May require |
| --- | --- | --- |
| `lib/` | Third-party code (currently `gamera`, a camera library) | nothing of ours |
| `core/` | Engine code that would work in another game | `core/`, `lib/` |
| `game/` | Hero Agency itself | `game/`, `core/`, `lib/`, `constants.lua` |

If `core/` needs a game value (a path, a size), the game passes it in as an argument.

## Runtime flow

`main.lua` forwards the LÖVE callbacks to a `SceneManager`, which holds one current scene.
Loading a scene calls `onExit` on the old one and `onEnter` on the new one.

## Core

- `class.lua`: creates class tables with single inheritance.
- `scene_manager.lua`: switches scenes and forwards `update`, `draw`, `wheelmoved`.
- `nodes/`: `Node` (has a position) is the base of `Scene`, `Sprite` and `Camera`.
- `graphics/`: `SpriteSheet` cuts an image into `TextureRegion`s.
- `math/`: `Vec2`, `Rect`.

A new LÖVE callback (such as `mousepressed`) needs three additions: `main.lua`, `SceneManager` and `Scene`.

## Game

- `scenes/`: one file per scene. A scene owns its camera and world objects.
- `encounter_map/`: a generated map of connected stages, arranged in floors.
- `encounter_stage/`: a stage made of rooms on a tile grid. The box and circle room shapes are
  placeholders, to be replaced by designed prefabs.

## Tests

`spec/` holds busted tests, run by plain LuaJIT without LÖVE. They can require any module that does
not call `love.*` when loaded or in the code under test.
