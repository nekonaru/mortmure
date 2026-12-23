## v1.6.0

Your best clear is now saved, level by level.

### New features

- **Saved level stars.** Winning records one to three stars from the wall health you kept, and a better replay can only improve it. Cleared levels show their stars on the map and can be replayed by tapping their node, without changing your current level. Progress saves now use schema version 2, with older saves migrated safely.

## v1.5.11

The optimization batch: less allocation, less work at startup, same feel at any frame rate.

### Improvements

- **Cached level specs.** `levelSpec()` is pure, so its results are memoized in a bounded cache instead of being recomputed dozens of times per map build.
- **Lighter startup.** The full time zone database is no longer initialized (only UTC is used), and notification setup runs after the first frame instead of blocking `runApp`.
- **Frame-rate independent motion.** Particle drag and coin flyers use delta-time based easing, so 60 Hz and 120 Hz devices feel the same.
- **Cached wall flash.** The radial gradient behind a wall hit is rebuilt only when its quantized alpha or the viewport height changes.

## v1.5.10

The second half of the audit backlog: data, abuse guards, projectiles and CI trust.

### Improvements

- **Doubler per attempt.** One doubler charge is used per attempt that earned anything (win, loss or quit), not once per win, so failing runs no longer keep the x2 for free. The x2 still lasts the whole attempt.
- **Recoverable saves.** A corrupt save is copied to `mortmure_save_v1_corrupt` before the app falls back to defaults, and every good save is kept as `mortmure_save_v1_bak`.
- **Clock guards.** Future wheel or last-seen timestamps are pulled back to now on load, and a monotonic day marker stops the daily reward from being re-claimed by moving the clock back.
- **Honest text.** Gem sources now say wheel, daily reward and achievements (gates never gave gems), and the QUAKE tip matches what the move does.
- **Calibrated projectile damage.** The never-read `dmgMul` field is gone; flame, blackhole, shuriken and boomerang get the damage scale measured from their kill rates.
- **Pinned CI.** The workflow declares `contents: read` and every action is pinned to a commit SHA.

### Notes

- Balance retuning is deliberately not in this release: the audit's own models disagree (the economy model says late levels are too hard, the perfect-aim bot says too loose), so it needs a real device playtest before touching the curve.

## v1.5.9

The P0 and P1 batch from the second audit.

### Bug fixes

- **Charging boss stays on screen.** A boss charge is now stopped at the wall, so it can no longer sink below it and grind the wall while every shot misses.
- **Boomerangs and shurikens come back.** Returning shots turn around at range (or at the horizon) and home in on the soldier, and can hit the same zombie again on the way back.
- **Wheel lands the real prize.** The pointer no longer rotates with the wheel, and the final angle is computed from the won segment instead of a random value.
- **Map music after resume.** The map no longer resyncs music or opens the offline dialog while a battle is on top of it.
- **Music in the background.** Music pauses when the app leaves the foreground and resumes on return, and a slow music synthesis can no longer overwrite a newer track choice.
- **Boss music after retry.** RETRY plays the area battle track again.
- **Correct lore reveals.** Zombies show up by their own unlock area (the list is not ordered), and bosses use the same discovery rule as the collection.
- **PLAY button overlap.** The zigzag offset moves the whole level row, so the level node never slides under PLAY.
- **New card survives a restart.** The seen card is saved after it is added.
- **Boss progress bar.** It reaches 100% once the boss has spawned.
- **Nuke vs bomber.** A bomber killed by a nuke no longer damages the wall on death.
- **Coin flyers** now fly to the coin counter at the top right.
- **Inline sheet notices.** Purchase errors inside the store and skins sheets are shown in the sheet, not as a hidden SnackBar behind it.

## v1.5.8

Your lifetime numbers finally have a home.

### Improvements

- **Lifetime stats in settings.** Kills, wins, best level, bosses defeated and claimed achievements are listed under the toggles, the same counters the achievements use.

## v1.5.7

The daily reward screen agrees with what claiming actually pays.

### Bug fixes

- **Honest daily streak.** After a missed day the sheet still highlighted the old streak day while the claim silently restarted at day 1. Both now use one rule: a streak only continues if the last claim was today or yesterday, with a unit test.

## v1.5.6

The pause panel now shows what you would lose by quitting.

### Improvements

- **Pause summary.** The pause panel lists zombies down, coins earned this run and remaining wall HP, so RESUME or QUIT is an informed choice.

## v1.5.5

The last paint allocations left the per-frame battle path.

### Improvements

- **No paint allocation per frame.** Wall glow, wall cracks, gate outline and gate cracks reuse the shared scratch paints, so the hot path allocates nothing while drawing.

## v1.5.4

Achievements now count every kill, and the trophy tells you when something is waiting.

### Improvements

- **Trophy badge.** A red dot on the trophy button appears while an achievement is ready to claim, and disappears once it is claimed.
- **All kills count.** Zombies killed in a lost run were never added to your lifetime kills, so kill achievements only moved on wins. They count now.

## v1.5.3

Eight achievements give your long-run stats something to pay out.

### New features

- **Achievements.** A trophy button on the map opens a sheet with eight goals built from stats you already have (wins, kills, best level, bosses defeated), each with a progress bar and a one-time coin or gem reward. Claimed goals are saved.

## v1.5.2

The wheel animation now runs on the frame clock.

### Improvements

- **Proper wheel animation.** The lucky wheel spins with an AnimationController instead of a hand-rolled 16 ms timer loop, so it follows the display refresh, pauses with the sheet, and cannot outlive the widget. The wheel face also stops repainting while it rotates (rotation is a transform).

## v1.5.1

Offline coins no longer depend on a cold start.

### Bug fixes

- **Offline reward on resume.** The welcome back check ran only when the map first opened, so resuming the app after hours in the background paid nothing. It now re-checks on resume (the pause handler already stamps the time), with a lifecycle test.

## v1.5.0

The rest of the audit backlog, closed.

### Improvements

- **Polite audio.** The game mixes with the player's own music instead of taking audio focus and pausing it.
- **Seamless music loop.** The music length is a whole number of beats and the tail crossfades into the head, removing the click at every loop point.
- **Sounds where they were missing.** Buying upgrades and skins plays a buy sound, claiming the daily or offline reward plays a coin sound, and an unused sound was removed.
- **Comfortable pause.** The pause button now has a 48 dp tap target, and key small labels (wheel cooldown, boss tips, tutorial hint) are one step larger.
- **Cheaper spawning.** Per-spawn random rolls use the shared hash RNG, so no Random is allocated for every zombie, kill or gate.
- **Calendar-safe daily streak.** Yesterday is computed from the calendar date, so the streak survives daylight saving changes.
- **Clean repository.** Committed golden-test failure images are gone (and ignored), and iOS declares portrait only, matching the runtime lock.

## v1.4.3

A corrupt save can no longer half-overwrite itself.

### Bug fixes

- **Atomic save loading.** Fields were applied one by one, so a save that failed midway kept a partial state that the next save wrote back over the original. Everything now parses first and commits only when all of it is valid, with a regression test.

### Improvements

- **Schema version.** Saves now record a schema version, so future changes can migrate old saves instead of guessing.

## v1.4.2

A boss level can no longer end before the boss shows up.

### Bug fixes

- **Skippable boss.** The boss spawn time was computed from a zombie count instead of the spawn schedule, and a cleared field counted as a win even with the boss still pending. It now spawns from the real schedule and a boss level only ends once the boss has appeared (and died), with a unit test.

## v1.4.1

Leaving the app now pauses the fight.

### Improvements

- **Auto pause on background.** Switching away from the game pauses the battle, so coming back never drops you into a live fight blind. A lifecycle test covers it.

## v1.4.0

The full audit pass: fair economy, one layout for every screen, aimed turrets and a lighter frame.

### New features

- **Critical hits.** 1 in 8 shots now crits for double damage with its own burst and CRIT! callout, matching what the README always promised.

### Improvements

- **One battle layout on every phone.** The wall, soldier and horizon are anchored to the bottom edge, so the zombie lane is always 310 units instead of shrinking on tall screens (it was 46% of the 16:9 length at 20:9). Window changes mid-run resync the geometry.
- **Turrets actually aim.** Turret shots fly at their nearest target instead of straight up, so the turret upgrade track pays off.
- **Simpler economy.** Coins settle once per run, even after a revive, and a defeat after a revive no longer counts as a second retry. Only the free wheel spin restarts its cooldown. The placeholder rewarded ad and the admin panel now exist only in debug builds.
- **Difficulty taper.** Zombie HP and wall damage keep their steep early curve but switch to 1.075 and 1.07 per level after level 25, so the late game stays winnable. Boss rage speed is capped at 2x and summoned minions drop a quarter of the coins.
- **Light frames.** No more list copies per shot, phasing zombie layers are bounded to the zombie instead of the screen, music synthesis runs in a background isolate, and adaptive quality can now recover on 60 Hz screens.
- **Battle robustness.** Long frames split into sub-steps so fast shots cannot tunnel through small zombies, the touch aims on finger down, and the back gesture opens the pause panel instead of dropping the run.

## v1.3.13

The revive button no longer promises a revive you cannot pay for.

### Improvements

- **Honest revive button.** With fewer than 15 gems it now reads NEED 15 GEMS and is disabled, instead of looking active and doing nothing, with unit tests for the label and the enabled rule.

## v1.3.12

Screen readers can finally name the icon-only controls.

### Improvements

- **Semantic labels.** The settings button, every tool button (store, wheel, daily, skins, bosses, lore) and the battle pause button expose proper labels, with a semantics test.

## v1.3.11

The kill combo is now visible while it boosts your coins.

### Improvements

- **Combo pill.** The battle HUD shows "xN COMBO" from a x2 combo up, so the coin bonus the combo already gave is no longer hidden, with a unit test for the label.

## v1.3.10

Upgrade cards tell you when coins are short.

### Improvements

- **Clear upgrade feedback.** Tapping a weapon, wall or turret upgrade you cannot afford now shows "Not enough coins" instead of doing nothing, with a widget test. This completes the same feedback for skins and store packs.

## v1.3.9

A paused battle stops costing frames.

### Improvements

- **Muted ticker while paused.** The battle loop now stops scheduling frames when the pause panel opens, instead of running the ticker callback every frame and discarding it. A regression test checks that frames stop on pause and resume after.

## v1.3.8

The store tells you when a coin pack is out of reach.

### Improvements

- **Clear pack feedback.** Tapping a coin pack you cannot afford now shows "Not enough gems" instead of doing nothing, with a widget test.

## v1.3.7

Offline earnings can no longer be lost by a stray tap.

### Bug fixes

- **Unclaimable offline reward.** The welcome back dialog could be dismissed by tapping outside (or the back gesture), silently dropping the coins. The only way out is now CLAIM, with a regression test.

## v1.3.6

The skins screen tells you when a skin is out of reach.

### Improvements

- **Clear purchase feedback.** Tapping a skin you cannot afford now shows "Not enough coins or gems" instead of doing nothing, with a widget test.

## v1.3.5

Closing the wheel mid-spin no longer crashes.

### Bug fixes

- **Wheel spin after close.** Closing the lucky wheel while it was spinning called setState on a disposed sheet. The animation now stops quietly, with a regression test.

## v1.3.4

Tapping a reminder takes you where it points.

### Improvements

- **Reminder deep links.** A tapped daily or wheel reminder opens that screen directly, from a cold start or while the game is running. Comeback reminders just bring you back to the map.

## v1.3.3

Menu music returns after battle, and the MUSIC setting now works live.

### Bug fixes

- **Menu music restored.** Returning from a battle now hands playback back to the menu track for the current area, instead of leaving battle music looping on the map.
- **Live MUSIC toggle.** Turning music off stops playback immediately, and turning it back on resumes the track that was playing.

## v1.3.2

The battle HUD stops rebuilding its widget tree every frame.

### Improvements

- **HUD repaint split.** The painter repaints through a notifier each frame while the HUD refreshes at 15 fps, so a tick no longer rebuilds the whole screen tree on low-end phones.

## v1.3.1

Last allocations removed from the zombie artist, and the end screen stops repainting.

### Improvements

- **No per-zombie paint allocation.** Outlines, boss rings and accessories now reuse the shared scratch paints, and weather thins out on the lower quality levels.
- **Idle end screen.** Once leftover effects settle, the victory and defeat panels no longer repaint at 60 frames per second behind the overlay.
- **Docs and CI.** The project tree in both READMEs is repaired (it was double-encoded) with correct counts and the new meta files, and the workflow actions move to v5.

## v1.3.0

Boss collection, reminder notifications and a faster battle renderer.

### New features

- **Boss collection.** All 40 bosses with portraits, locked or defeated state, and a tip for every move, including the strafe move that had no entry before.
- **Reminder notifications.** Optional OS reminders (off by default) for the daily reward, the free wheel spin and coming back after a break.

### Improvements

- **Low-end performance.** The static background is recorded once and replayed, paints and text layouts are reused instead of allocated per frame, effects are capped, and quality steps down automatically when frame time runs long.

## v1.2.8

The menu sounds like the area you are in, too.

### Improvements

- **Menu music per area.** The map track shifts key with the area theme, matching the battle track.

## v1.2.7

Every boss design now has its own presence.

### Improvements

- **Per-boss aura.** Boss auras cycle four colour palettes and pulse tempos by design, on top of their own skin, cloth and accessory.

## v1.2.6

Every area sounds different now.

### Improvements

- **Per-area music.** The battle track shifts key with the area's theme, so each of the 8 sceneries has its own pitch.

## v1.2.5

Blood, sparks and debris now fly in the direction of the hit.

### Improvements

- **Directional particles.** Fast particles stretch into streaks, so every impact reads as a spray instead of a dot.

## v1.2.4

Small touches that make the fight feel physical.

### Improvements

- **Wall hit sound.** Every strike on the wall thuds, throttled so a crowd never turns it into noise.
- **Richer soldier.** Boots, a belt and a backpack behind the torso.

## v1.2.3

Bosses now look and sound like bosses.

### Improvements

- **Boss presence.** A pulsing aura, a ground ring and shoulder spikes set bosses apart from the horde.
- **Boss music.** A darker, faster track takes over when a boss spawns.

## v1.2.2

Combat feels heavier: hits stagger the horde and attackers lean into the wall.

### Improvements

- **Hit stun.** A burst of fire briefly staggers a zombie's walk.
- **Wall lunge.** Zombies pressing the wall lean into each strike.

## v1.2.1

Endless mode keeps its teeth: the horde curve now scales slightly harder in the late game.

### Improvements

- **Late-game curve.** Zombie HP growth is nudged up so maxed reference gear no longer trivially clears deep areas, verified by a 160 level bot run.

## v1.2.0

The look catches up with the game: hand-built zombie art, living scenery and stronger effects.

### New features

- **Rebuilt zombie art.** Every zombie now has an outlined silhouetted body, two-tone shading, swinging legs, reaching arms with hands, a jaw with teeth and glowing eyes, plus its helmet, cone, shield, bomb, horns, cape or crown.
- **Boss auras.** Shielding bosses flash a visible shell, and slowed or phasing ones shimmer.

### Improvements

- **Living scenery.** A light pool near the wall, a soft vignette, and a weather layer per theme (rain, snow, embers, drifting leaves, fog, ash, spores, sparks).
- **Stronger juice.** Pop texts overshoot and tilt as they appear, every projectile leaves a motion trail, and the soldier's gun recoils with a star-shaped muzzle flash.
- **Chunkier wall.** The wall is taller, with a contact shadow and a rim light so it reads against the ground.
- **Bigger zombies.** Zombies are drawn larger, closer to the original game's presence on screen.

## v1.1.0

The horde gets tougher and the game deeper: new enemies, bosses, weather and player boosts.

### New features

- **Horde director.** An easy first attempt now draws a bonus horde of tougher zombies worth double coins.
- **Retry boost.** After a lost try, the next attempt on that level hits a little harder, quietly.
- **VIP pass.** Seven days for 150 gems: +50% coins from every zombie.
- **Coin doubler.** The wheel can grant 2x coins for your next three victories.
- **Extra wheel spins.** A rewarded-ad spin (a placeholder until an ad SDK is connected) and a golden spin for 10 gems that always pays coins x3.
- **Weather.** Every theme has its own weather layer: rain, snow, embers, fog, spores and more.
- **Intro scenes.** Three short pages on the first launch explain the wall, aiming and upgrading.
- **New zombie cards.** A victory that introduces a new zombie shows its name once.
- **Boss intel.** The horde file lists each discovered boss's abilities.
- **Admin panel.** Hidden developer shortcuts behind a long press on the version in Settings.

### Improvements

- **More content.** 41 weapons, 40 zombie types, 40 boss designs and 13 boss abilities (slam, heal, shield and curse joined the roster).

## v1.0.0

Mortmure arrives: hold the wall against the horde in a fully offline mobile wave-defense shooter.

### New features

- **Wall defense battles.** Slide to aim, the gun fires by itself, and every zombie that reaches the wall bites a chunk out of it.
- **40 weapons with 15 projectile kinds.** Rocks, boomerangs, spears, flames, rockets, grenades, black holes, lasers, rail shots, chain lightning and more, one new weapon per area.
- **22 zombie types.** Runners, brutes, spitters, shielded, armored, bombers, flyers, phasing wraiths and more, each with its own look and behavior.
- **10 boss designs with rotating abilities.** Charge, acid spit, summon, armor shell, rage, quake, side dash and regen, cycling stronger after the first 10 areas.
- **Turrets and glass gates.** Side turrets fire on their own, and breaking a glass panel grants a wall heal, coins, a nuke, a coin buff or a freeze.
- **Combos, critical hits and revive.** Combo milestones pay more coins, one free revive per battle, and a second one for 15 gems.
- **Endless progression.** 10 levels per area, 40+ areas, 8 scenery themes, 12 wall tiers and three upgrade tracks (weapon, wall, turret).
- **Full meta economy.** Coins, gems, a 7 day daily reward, a lucky wheel, offline earnings and 7 soldier skins.
- **Procedural everything.** All art, sound effects and music are generated in code, with no image or audio assets to load.

### Improvements

- **Native build.** The whole game is Flutter and Dart compiled to native machine code on Android and iOS, not a web view.

