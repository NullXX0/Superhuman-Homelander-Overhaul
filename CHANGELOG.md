# Changelog

## v1.0.0-hl.15 — Custom controls and heat vision

- Open **F5** or **View + D-pad Right** while idle on foot to edit 20 control rows. Assign a single button or a two-button combination, clear an input, or restore the defaults. VISE saves changes locally.
- Set **Uppercut** independently of **Descend / land**. Clear the gamepad uppercut to keep **B** free for store exits. On-foot punches and neck grabs can now have their own controller buttons.
- On foot, the head follows the aim point. When the camera faces the player, the eyes glow while the head turns into alignment.
- Added a second check for characters and vehicles along the reticle when a long trace misses. The check uses the nearest visible target and keeps the cover test between the eyes and the target. Flight aiming is unchanged.

## v1.0.0-hl.12 — On-foot blast protection

- Fixed a switch to flight protection that interrupted active ground protection when a power detonated a nearby vehicle. The delayed shockwave now keeps the same protection too.
- Excluded the player from the mod’s own shockwave force. Cars, props and other characters still react.
- Added `impact12:` entries in `vise.log` for vehicle explosions and movement during a blast.
- Some explosions can still cause a step or slide, including early in a session. This update leaves walking and flight controls unchanged.

## v1.0.0-hl.10 — Cape lining and bullet reactions

- Added an inward-facing surface to the cape. Reimport the new `Optional/Homelander.glb` in VicePeds to see it.
- Stopped the shoulder flinch and backwards step from gunfire on foot. Ground protection now handles the default stumble setting and restores the flags it changed when you leave the ground.
- Removed the standing slide correction from the hl.8 experiment. Walking stays under player control.
- Includes the moving heat vision origin fix from the previous previews.
- **Known issue** — Nearby explosions can still push the player or trigger a reaction even when health stays full.

## v1.0.0-hl.8 — Standing impact preview

- Test a short horizontal correction when gunfire or a nearby blast moves a stationary player. Movement input immediately cancels the correction.
- Leave vertical movement alone and skip large displacements, character switches, cutscenes, vehicles and flight.
- Record the requested correction and remaining drift in `vise.log` so testers can check whether the game moves the character again.

## v1.0.0-hl.7 — Ground protection preview

- Test blocking damage directly on the player while standing or walking. This can prevent other kinds of damage as well as bullets and blasts.
- Restore damage reception on leaving the ground, entering a vehicle, switching characters or starting a cutscene if the guard changed it.
- Log a short sample of player motion around nearby impacts. The mod does not freeze the player or override walking velocity.

## v1.0.0-hl.6 — On-foot impact preview

- Set the bullet reaction chance to zero and request both explosion reaction flags while the on-foot guard is active.
- Added blast protection and ragdoll blocking for bullet and explosion impacts. The stronger standing guard also blocks knockdowns from other causes while grounded.
- Release the standing ragdoll lock for jumps, falls, climbing and swimming. Restore the settings changed by the guard on vehicle entry, character switch and cutscenes.
- Kept the exact hl.5 heat vision script. No new controls, audio, model or plugin files.

## v1.0.0-hl.5 — Movement and impact preview

- On foot, request the player’s bullet reaction suppression and bullet-impact ragdoll block alongside the existing health protection. Leave other ragdoll types enabled.
- Compare the skeleton root and the player’s position before drawing heat vision. When the pose trails by one frame, move the eye positions and the body outline together. Account for turns in flight and discard old samples across character and movement changes.
- Added limited diagnostic messages to vise.log. The package still contains 252 files, including all 220 sounds.
- Tested with simulated inputs and poses. Visual confirmation in game is pending.

## v1.0.0-hl.4 — Powers loading fix

- Fixed a packaging error in hl.3 that caused VISE to skip the powers while the optional skin still loaded.
- Bundled eight movement modules into one file. The clean package now contains 252 files, down from 259, and keeps all 220 sounds including the 13 voice clips.
- Added package validation and clean upgrade instructions. Replace the previous control_powers folder in full to remove obsolete files.

## v1.0.0-hl.3 — Voice reactions

- Added five short edits of the existing EAJ recordings, bringing the total to 13 dialogue clips. No additional voice packs are needed.
- Added cues for returning a shield volley and finishing a vehicle crush. Varied the reactions to punches, throws, thunderclaps and hard landings.
- Reserved the full speech for three distinct kill events within 12 seconds. Counting continues while another line plays or cools down.
- Prevented overlapping dialogue and spaced out related cuts. A neck-grab line now stops if the grip breaks, the target dies or a rescue starts.
- Lowered wind, beam, burn and charge loops during dialogue. Existing controls, plugins, character model and animations are unchanged.

## v1.0.0-hl.2 — Complete package

- Bundled the 1,370 original Superhuman animation files and cpl_part.zcd with the modified scripts, audio and both native plugins.
- Included the Homelander model in Optional/Homelander.glb. Jason is the target slot in VicePeds.
- Added keyboard and controller tables, grip combinations, installation checks and troubleshooting. Gameplay code is unchanged from hl.1.

## v1.0.0-hl.1 — Homelander Overhaul

- Added walking attacks, neck grabs, upper-body poses and a heat-vision charge with updated eye tracking.
- Added targeted limb damage, staged vehicle deformation and a flight wake that affects nearby props.
- Added contextual voice lines and updated sound effects. The optional Homelander model was a separate download in this release.
- Included source and build instructions for both VISE plugins. Requires game build 1.0.2.1.

## v1.0.0

First public release. Flight with six speeds, telekinesis, laser eyes, bullet shield, air combat, lightning run, wall impacts, underwater flight and mid-air vehicle boarding. 1,300+ custom animations, separate for Jason and Lucia. Needs VISE 0.9.10.
