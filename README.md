# ScavSpells 1.0.1
Mage utility and proc alerts for WoW Forever 1.60.1 (build 71346, interface 16001). English spell names and Horde city destinations are used. Other clients and locales are not certified.

## Install / upgrade
Exit the game or log out, back up your existing ScavSpells folder and character SavedVariables, then replace the addon folder with the ScavSpells folder in this archive under Interface/AddOns. Enable the addon and log in (or /reload). Keep the folder name ScavSpells. Do not delete SavedVariables: ScavSpellsDB is per character and its schema is unchanged. No external addon is required.

## Utility bar
Water and food cast the highest known rank; hover for lower ranks. Teleport and portal default to Orgrimmar, with Undercity and Thunder Bluff alternatives when learned. Flyouts open outside combat toward available vertical screen space. Portal cast starts announce to raid or party (raid first), never solo; each destination has a separate 10-second throttle, including canceled casts. Reload resets the throttle.

The centered mana gem button counts carried physical gems and displays the strongest available texture. Click to consume Ruby, Citrine, Jade, then Agate, subject to the shared cooldown. Zero is displayed when empty. One character macro, ScavSpellsGems, is created if possible. Exact legacy generated macros are migrated; customized macros are not overwritten. If the macro is unavailable, the secure item fallback is fixed during combat. No automatic item use occurs.

The red preparation button prioritizes missing known gems, then highest-rank water and food below thresholds (40 and 20 by default). It hides when stocked or in combat. Click to conjure the indicated supply.

## Settings and alerts
/ss opens Preparation, Alerts and Appearance tabs. Apply saves numeric thresholds, icon size (24–80) and spacing (0–20); alert toggles, sound choices and layout apply immediately. Sound choices: Default, Chime, Bell, Ping, Double tone. Selecting previews the sound. Sounds default off. Native gain sounds use Master and a 1.5-second throttle; they may play outside combat even when the visual is hidden. Default uses the original chime for native alerts and game sound 8959 for other alerts.

Alerts: Fingers of Frost, Clearcasting, Missile Barrage, missing Ice Barrier, Heating Up, Arcane Blast, missing armor and missing intellect. All proc alerts remain eligible outside combat by default, while their underlying auras are active and readable by the existing backend. Fingers of Frost always remains eligible. Existing characters are migrated once to enable outside-combat proc visuals; /ssalerts outside can still toggle other proc visuals, and Restore Defaults enables them again. Armor and intellect reminders are outside combat only. Ice Barrier is missing-only in combat, estimated from a cached aura and 60-second cast timer; early shield break cannot reliably be detected. Arcane Blast is experimental. Native card labels appear in preview only. Native sounds require client aura sound APIs. Native proc visibility and secret aura values are not read directly by the addon.

Move either bar independently via Appearance; movement expires after 30 seconds (utility relock may be deferred in combat). Restore defaults resets preferences, not positions. Settings changes are restricted during combat.

## Commands
- /ss — settings
- /ss move — toggle utility movement
- /ss reset — reset utility position
- /ss refresh — rediscover spells
- /ss debug — spell discovery diagnostics
- /ssalerts — toggle alert movement/preview
- /ssalerts reset — reset alert position
- /ssalerts outside — toggle other proc visuals outside combat
- /ssalerts debug — alert backend and native sound registration diagnostics

## Credits and distribution
Native aura display pattern, Forever aura IDs, native sound registration and Media/ProcChime.wav adapted from Arcanum, copyright (c) 2026 Alfonso, MIT; see LICENSE-Arcanum.txt. Bell, Ping and DoubleTone were generated for ScavSpells. No license for the original ScavSpells code is asserted here; the owner should choose one before public redistribution. See CHANGELOG.md and RELEASE-AUDIT.md.
