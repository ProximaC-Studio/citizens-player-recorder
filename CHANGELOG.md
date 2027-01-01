# Changelog

## 1.11.1

- Fix state capture and playback for Citizens NPCs by accessing their live entities through Denizen.
- Add isolated server tests for state roundtrips, playback and restoration across all bridge-supported mobs.

## 1.11.0

- Add camel sitting and dashing states recording and playback.

## 1.10.0

- Add pig saddle state recording and playback.

## 1.9.0

- Add polar bear standing state recording and playback.

## 1.8.0

- Add fox sitting, crouching, sleeping, leaping, interested and faceplant states via the bridge recording and playback.

## 1.7.0

- Add zombie age, raised arms, equipment and swing frames when available recording and playback.

## 1.6.0

- Add bee anger, stung and nectar states; flight follows the recorded path recording and playback.

## 1.5.0

- Add panda sitting, rolling, sneezing, lying on its back and eating recording and playback.

## 1.4.0

- Add parrot color and sitting recording and playback.

## 1.3.0

- Add horse color, style, saddle, rearing and eating recording and playback.

## 1.2.0

- Add sheep color and sheared-state recording via the optional Paper state bridge.
- Add the state bridge and retain legacy recording support.

## 1.1.0

- Add `/record startnpc` for selected fox, wolf and cat NPCs.
- Replay movement and supported animal poses on NPCs of the same type.
- Keep existing player recordings compatible and filter random playback by NPC type.

## 1.0.1

- Fix player NPC validation by checking the Citizens entity type. Denizen's `type` tag returned `NPC` for player NPCs.
- Add a regression check to the smoke test.

## 1.0.0

- Add tick-based player movement and equipment recording.
- Add Citizens playback, looping, random selection, speed control and state restoration.
- Persist recordings and NPC assignments through Denizen flags.
- Add installation guidance and an optional isolated smoke test.
