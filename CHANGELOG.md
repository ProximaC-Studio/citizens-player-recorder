# Changelog

## 1.0.1

- Fix player NPC validation by checking the Citizens entity type. Denizen's `type` tag returned `NPC` for player NPCs.
- Add a regression check to the smoke test.

## 1.0.0

- Add tick-based player movement and equipment recording.
- Add Citizens playback, looping, random selection, speed control and state restoration.
- Persist recordings and NPC assignments through Denizen flags.
- Add installation guidance and an optional isolated smoke test.
