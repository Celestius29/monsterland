# MONSTERLAND

A voxel sandbox creature-collection RPG for Windows, built with Godot 4.8 and GDScript.
Project rules and design decisions are in [CLAUDE.md](CLAUDE.md).

**Status:** Milestone 1.1, player controller and camera, in a greybox test area.

## Run

Open the folder in Godot 4.8 and press F5, or run `godot --path .`

| Control | Action |
| --- | --- |
| W A S D | Move |
| Shift | Sprint |
| Space | Jump |
| Mouse | Look |
| Scroll wheel | Zoom (third person) |
| V | Switch between third and first person |
| E | Interact (bound, nothing uses it yet) |
| Esc | Release the mouse. Click or press Esc again to resume |

## Structure

| Script | Responsibility |
| --- | --- |
| `scripts/player/player_input.gd` | Reads devices, owns mouse capture, reports player intent |
| `scripts/player/player_controller.gd` | Moves the `CharacterBody3D` |
| `scripts/player/camera_controller.gd` | Yaw, pitch, zoom, collision and camera mode |
| `scripts/player/player_model.gd` | Hides the placeholder body but keeps its shadow |
| `scripts/ui/hud.gd` | Shows the camera mode and prompts |
| `scripts/core/main.gd` | Connects the player to the HUD, respawns after a fall |

Movement and camera settings are exported. Select `Player` or
`Player/CameraController` in `scenes/player/Player.tscn` to change them.

One world unit is one metre, which is one block. Physics layer 1 is the world and
layer 2 is the player. The camera only collides with layer 1.

## Test

```
godot --headless --path . --import
godot --headless --path . res://tests/test_player_foundation.tscn
```

Add `-- --shard=1/4` (up to `4/4`) to split the suite across parallel processes.
Run it once without `--headless` as well: only a windowed run can check the real
cursor. Keep that window focused, because losing focus releases the mouse.
