# Release audit
Baseline: user-tested 0.5.8 (28/28); cumulative 325 passes across accepted milestones, seven waived earlier runtime checks. 1.0.0 requires fresh in-game acceptance.

Reviewed both Lua sources, TOC, media and existing documentation. Removed unused addon/dirty locals and duplicate overwritten drag scripts. Fixed refreshControls resetting unapplied size/spacing on sound selection or layout changes; reset and reopening still populate saved values. Alerts.lua, gem macro, assets, saved-variable keys and interface unchanged. Corrected stale README version history. Arcanum license and chime match original archive byte-for-byte.

Combat review: secure assignments and layout guarded by combat checks; preparation visibility uses state driver; gem count and textures update during combat; indexed aura scans restricted to out of combat; native holders avoid reading native child visibility. Static review is not a proof of taint safety. Existing flyout visibility during combat transition and moving utility across combat transition merit regression checks. Portal announcements use known spell IDs and per-city throttle. Native sound registration tracks IDs and choices, reports failures; failed removal can leave old registration active.

Performance: inventory scans repeat per tracked item on bag events; maintenance scans spellbook and auras outside combat on registered events; alert rendering runs at 0.2-second intervals. No profiling available; retain tested behavior rather than introduce unmeasured optimization. Existing limitations: Ice Barrier timer cannot detect early break, experimental Arcane Blast, English name matching, fixed secure item fallback, native labels preview-only, native sounds may play outside combat. Seven waived earlier checks cover Ice Barrier recast, Heating Up and stacks, native durations, Arcane Blast and stacks/expiry; later native timer readability was tested but not all waived scenarios independently confirmed.

No new overall project license selected; owner approval required before public distribution. Lua 5.4 syntax check and archive integrity check are static only; no Forever client available.

## 1.0.1 follow-up
Outside-combat proc visibility uses the existing db.outside path. A one-time per-character migration enables it; Restore Defaults now enables it. No aura lookup, secure action, or sound registration changes. Runtime verification pending.
