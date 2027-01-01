# Testing

## Isolated smoke test

Use a disposable server world. The optional harness creates and removes a Citizens NPC and temporarily stores a synthetic recording. Do not install it on a production server.

1. Install `recorder.dsc` and copy `tests/smoke.dsc` into `plugins/Denizen/scripts/`.
2. Run `/denizen reload scripts`.
3. From the server console, run `ex run cpr_smoke instantly`.
4. Expect `CPR smoke PASS` after a few seconds. Check the console for errors.
5. Remove `smoke.dsc` and reload scripts.

The smoke test exercises synthetic NPC playback, pause/resume, speed changes and restoration. It does not simulate a real player's input or verify client rendering.

## In-game acceptance checks

1. As an operator, start `/record start test_intro`. Walk, sprint, jump, crouch, swing both hands, switch hotbar items and equip and remove armor. Run `/record stop`.
2. Check `/record list` and `/record info test_intro`. Confirm duration and author.
3. Select a spawned player NPC with `/npc select <id>`. Run `/record play test_intro`. Observe movement and equipment from another client, then check the NPC returns to its starting state.
4. Start `/record loop test_intro`. Change speed to 0.5 and 2, pause and resume, then stop with `/record stopnpc`. Check repeated loops do not drift.
5. Select a second NPC facing a different direction and loop the same recording. Verify independent playback relative to each starting orientation.
6. Run `/record random` with multiple saved recordings. Check the chosen recording loops. Try `/record stopall`.
7. Test `cancel`, a duplicate name, an invalid name, a missing recording, an invalid speed and a missing NPC selection.
8. Test permissions with a non-operator account. Verify each permission grants only the commands listed in the README.
9. Record until the configured limit. Confirm automatic save. Disconnect or change worlds during a separate capture and confirm it is discarded.
10. Start a loop, despawn or unload the NPC, then respawn or reload its chunk. Check playback resumes. Stop while despawned and verify restoration on respawn.
11. Restart the server cleanly. Confirm saved recordings and looping assignments survive. Test script reload during a loop and during capture.
12. With a representative 20–50 NPCs, monitor tick time and memory using your server's profiling tools. Check the console for repeated errors and adjust the workload if needed.

## Validation performed for 1.0.0

An isolated Paper 26.1.2 build 74 server with Citizens build 4268 and Denizen 1.3.5 build 7316 loaded the script. The included synthetic smoke test passed. A separate simulated capture test exercised frame accumulation and saving using a Citizens NPC as the source, with player-only checks substituted in the test copy.

A clean restart also preserved a synthetic recording and restored its looping NPC after the NPC's chunk was loaded. The test confirmed the assignment remained present while the chunk was unloaded.

Live player capture, permission enforcement, client-visible rendering and 20–50 NPC performance still require the in-game acceptance checks above.

## Animal NPC smoke test

On an isolated Paper server with Citizens and Denizen, load `recorder.dsc` and
`tests/animals.dsc`, then run `ex run cpr_animal_smoke instantly` from the
console. The harness creates and removes temporary wolf and fox NPCs, checks
sitting and fox crouching, and checks playback and restoration. Inspect the
console for Denizen errors. Also manually record and replay a moving fox and
cat with `/record startnpc <name>`, `/record stop` and `/record play <name>`.
Verify that a mismatched NPC type is rejected and existing player recordings
still work. Test with your intended server version because fox NBT is version-sensitive.

## Paper state bridge

Build with `gradle -p bridge build` using JDK 21. Set `DENIZEN_JAR` and
`CITIZENS_JAR` to the matching plugin JAR paths. The bridge compiles against
Paper 1.21.1 API. Alternatively, `bridge/build.sh 1.11.1` accepts
`PAPER_API_CLASSPATH` containing the Paper API, its dependencies, and the
Denizen and Citizens JARs.

Run the included codec check with the same classpath:

```sh
java -cp "bridge/build/classes:$PAPER_API_CLASSPATH" studio.proximac.cprstate.CodecCheck
```

On an isolated Paper server, install the bridge, Citizens, Denizen and
`recorder.dsc`. Record a sheep while changing its color and sheared state.
Replay on another sheep and verify the states and restoration on
`/record stopnpc`. Check the console for errors. Repeat on the intended Paper
version before production use.

## All bridge states

On a disposable Paper server, install the matching bridge, Citizens, Denizen,
and `recorder.dsc`. Copy `tests/bridge.dsc` into the Denizen scripts directory
and reload scripts. Run `ex run cpr_bridge_test instantly` from the console.
Expect ten `CPRTEST OK` lines and `CPRTEST COMPLETE failures=0`. Remove the
test script and reload afterward.

The 1.11.1 test passed on Paper 26.1.2 build 74, Citizens 2.0.44 build 4268
and Denizen 1.3.5 build 7316. It checks state roundtrips, synthetic path
playback and restoration. Client-visible animation and real NPC AI behavior
still need manual verification on the target server.
