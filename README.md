# Citizens Player Recorder

Record player actions or selected animal NPCs with Denizen, then replay them on Citizens NPCs. Each NPC uses its own starting position and facing direction. Multiple NPCs can play recordings independently.

## Requirements

- Paper 26.1.2, build 74 was used for the isolated smoke test.
- Citizens 2.0.44 build 4268 and Denizen 1.3.5 build 7316-DEV were used for that test.
- No additional plugins or client mods are required.

## State bridge

Install the optional `citizens-recorder-states-<version>.jar` from the same
release in `plugins/` to record the additional mobs and their poses. It requires
Java 21+ and a compatible Paper server. Citizens and Denizen remain required.
Restart the server after installing the bridge, then reload `recorder.dsc`.
Fox, wolf and cat recordings from 1.1.0 can still use the legacy backend.

## Installation

1. Download `recorder.dsc` from the release or repository.
2. Place it in `plugins/Denizen/scripts/`.
3. Run `/denizen reload scripts` or `/ex reload`.
4. Check the console for Denizen errors.

To try it, run `/record start intro`, perform your actions, and run `/record stop`. Select a spawned player NPC with `/npc select <id>`, then run `/record loop intro`.

## Commands

| Command | Purpose |
| --- | --- |
| `/record start <name>` | Start capturing your actions. |
| `/record startnpc <name>` | Record a selected supported NPC. |
| `/record stop` | Save the current recording. |
| `/record cancel` | Discard the current recording. |
| `/record play <name>` | Play once on the selected NPC. |
| `/record loop <name>` | Loop on the selected NPC. |
| `/record random` | Pick a saved recording and loop it on the selected NPC. |
| `/record pause` / `resume` | Pause or resume the selected NPC. |
| `/record stopnpc` | Stop the selected NPC and restore its saved state. |
| `/record stopall` | Stop all recorder assignments. |
| `/record speed <0.25-2>` | Change the selected NPC's playback speed. |
| `/record list` | List recordings and their durations. |
| `/record info <name>` | Show the author and frame count. |
| `/record delete <name>` | Delete a recording after stopping its assigned NPCs. |
| `/record help` | Show command help. |

Names are case-insensitive and contain 1–32 letters, digits, underscores or hyphens. Existing names cannot be overwritten. Use `delete` first to replace a recording. Commands require a player; `stopall` and management commands are available in game.

## Recording an animal NPC

1. Select a spawned supported NPC with `/npc select <id>`.
2. Run `/record startnpc fox_scene`.
3. Move the NPC using Citizens navigation or another script. Change its poses while recording.
4. Run `/record stop` to save.
5. Select another NPC of the **same type** and run `/record play fox_scene` or `/record loop fox_scene`.

The recorder samples the selected NPC itself. Changing your selection after starting does not change the source. It saves the path relative to the source's initial position and facing, so the destination can start elsewhere. Stop competing navigation or AI on the playback NPC if it fights the recorded path.

Animal recordings capture wolf and cat sitting, plus fox sitting, crouching and sleeping. With the state bridge, sheep recordings also capture color and sheared state. Standing is represented by the absence of the corresponding pose. Fox poses use Minecraft's entity NBT fields, which are version-sensitive. The legacy backend does not capture brief pounce, interested or faceplant flags. Natural AI can change poses between samples. Test on your server version before filming.

## Additional bridge states

- Horse color, style, saddle, rearing and eating.

## Additional bridge states

- Parrot color and sitting.

## Additional bridge states

- Panda sitting, rolling, sneezing, lying on its back and eating.

## Additional bridge states

- Bee anger, stung and nectar states; flight follows the recorded path.

## Additional bridge states

- Zombie age, raised arms, equipment and swing frames when available.

## Additional bridge states

- Fox sitting, crouching, sleeping, leaping, interested and faceplant states via the bridge.

## Additional bridge states

- Polar bear standing state.

## Additional bridge states

- Pig saddle state.

## Additional bridge states

- Camel sitting and dashing states.

## Permissions

| Permission | Access |
| --- | --- |
| `recorder.record` | Start, stop and cancel recordings. |
| `recorder.play` | Playback, speed, pause, resume, stopnpc, list and info. |
| `recorder.manage` | Delete recordings and stop all assignments. |
| `recorder.admin` | All recorder commands. |

Server operators have access to all recorder commands.

## Configuration and storage

Edit `cpr_settings` at the top of `recorder.dsc` and reload scripts.

- `max_seconds` defaults to 60. Use a positive whole number. Recording automatically saves at the limit.
- `randomize_loops` defaults to true. A loop starts after a random delay of up to 20 ticks.

Recordings are stored as permanent Denizen server flags under `cpr_records`. NPC assignments and their base location, speed, pause state and original settings are stored as Denizen NPC flags. Denizen and Citizens persist these through their normal saves. Back up their data directories before upgrades. An abrupt crash can lose changes since the last save.

Looping assignments resume when their NPC becomes available after a restart or chunk unload. One-shot playback ends on despawn or reload. Stopping returns the NPC to its original location and restores its equipment, sneak state and lookclose setting. Restoration waits until the NPC spawns if necessary. Starting playback stops current walking and disables lookclose. Other scripts or traits that move the NPC can still interfere, so disable those while using the recorder.

In other Denizen scripts, saved data can be read with `<server.flag[cpr_records.intro]>` and frames with `<server.flag[cpr_records.intro].get[frames]>`. Version 2 animal recordings also include an `entity_type` and optional `animal` state changes in each frame. Older player recordings remain supported. Each frame is a MapTag with position, relative yaw, pitch, sneak, sprint and ground state. Equipment and swing keys appear when they change or occur. The format is versioned with the record's `version` key.

## What is captured

- Position and view yaw/pitch each server tick, relative to the recording's start and facing.
- Walking, running, jumps and falls through the recorded positions.
- Sneaking, sprint and ground-state samples.
- Main-hand and off-hand swings from player animation events.
- Main-hand, off-hand and armor changes, including ItemTag metadata.

Playback interpolates position and view rotation at slower speeds. At faster speeds it processes crossed action frames. Each loop uses the same fixed origin to avoid drift.

### Limitations

For player recordings, Citizens player NPCs do not expose every player animation or a separate, reliably scriptable body/head rotation. View yaw and pitch drive NPC facing. Sprint and ground state are captured for context; movement follows the recorded path and does not guarantee a distinct sprint or jump animation. Jumps use vertical movement. Item changes alter NPC equipment without consuming items. Block edits, damage, interaction effects, inventory transfers, eating, bow firing, swimming and other gameplay effects are not replayed. Rapid actions within one tick can coalesce. Playback teleports the NPC along the path and does not perform collision avoidance.

Recording ends and is discarded on disconnect or world change. A script reload discards active captures. Server lag changes the real-time duration of tick-based recordings. Check performance with your actual NPC count before using 20–50 simultaneous loops.

## Troubleshooting

- **Unknown command** — Check the file extension, script directory and Denizen reload output. Check for another plugin registering `/record`.
- **No selected NPC** — Run `/npc select <id>` and ensure it is a spawned player-type NPC before starting playback.
- **NPC looks elsewhere or moves unexpectedly** — Disable competing Citizens traits, navigation or scripts. Stop and restart playback.
- **No visible equipment or swings** — Confirm the NPC type matches the recording and test with another client. Citizens and client versions can affect rendering.
- **Missing recording after a crash** — Check Denizen's saved flags and backups. Normal persistence depends on server saves.

## References

- [Denizen meta documentation](https://meta.denizenscript.com/)
- [Citizens documentation](https://wiki.citizensnpcs.co/)
- [Testing guide](TESTING.md)
