# Zombie Leonida · The Horde

**02:13. Five seconds until the siren fades. How many waves can you survive?**

[Download v0.4.0 (ZIP)](https://github.com/v3ry/zombie-leonida/releases/download/v0.4.0/Zombie-Leonida-0.4.0.zip) · [Report a bug](https://github.com/v3ry/zombie-leonida/issues)

Unofficial single-player survival mod for GTA VI. Experimental build targeting **VISE 0.5.2 with Luau, game 1.0.2.1**. French HUD. No game files, loader or SDK included. Tested with a simulated host, not a full gameplay run.

## Install & play

1. Back up your save. Close the game and extract the release ZIP into the game directory containing `scripts/`. Merge folders, do not replace the whole directory. Keep `zombie-leonida.luau`, `horde040/`, `night030/` and `zombie020/` together in `scripts/`.
2. Start story free roam on a separate save, on foot near pedestrians. Avoid overlapping missions, jobs and weather mods. **F3** starts the challenge; press **F3** again to stop. Never use online.
3. To uninstall, stop the challenge, quit and remove only those four entries. If a crash interrupts time/weather restoration, reload your clean save.

## What changes

| Wave | Active limit | Runners among new recruits |
| --- | ---: | --- |
| 1 | 8 | Every fifth |
| 2 | 12 | Every fourth |
| 3 | 16 | Every third |
| 4 | 20 | Every second |
| 5+ | 24 | Every second |

Each wave recruits for up to 90 seconds, then stops adding reinforcements for 30 seconds. Surviving infected keep chasing. A warning sounds five seconds before the next wave. Pace rises until capped. The HUD shows survival time, personal best, wave, active infected, direct kills and seconds until the next wave.

This mod recruits existing nearby pedestrians, not guaranteed spawns. Empty streets mean smaller waves. Kills only count when the engine attributes a tracked death directly to the player, not a vehicle or despawn. Best time is stored via `vise.storage` at intervals and on normal stop, not in a game save.

Night mode requests fog and locks the clock, with a tinted vignette, synthetic ambience, spatial growls and an original siren. The shuffle varies movement speed rather than replacing animations. Weather, blood and NPC reactions depend on the engine. Stop attempts to restore clock, weather and tracked NPC effects. Use a separate save.

## Français

Décompresse le ZIP à la racine du jeu en fusionnant `scripts/`. En exploration libre, hors mission, appuie sur **F3** pour démarrer ou arrêter. La première sirène te laisse cinq secondes. Les vagues durent deux minutes : jusqu’à 90 secondes de contagion puis 30 secondes sans renforts. Les survivants restent dangereux. Le nombre d’infectés dépend des passants présents. Record local via VISE. Version expérimentale : teste sur une sauvegarde séparée, hors ligne.

## Testing

With Python 3 and the Luau CLI on PATH: `python3 tests/run.py`. Uses a mock of VISE, including an intentional failure to exercise cleanup. For live testing check `vise.log` for `[zombie-leonida]`, verify the siren, second wave, score and restored weather after F3. Report game and VISE versions plus relevant log lines only.

Includes the v0.1 chase, v0.2 shuffle, blood and growls, v0.3 Nightfall and v0.4 waves. Independent fan project by v3ry, not affiliated with Rockstar Games or Take-Two Interactive.
