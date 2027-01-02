<div align="center">

<a href="https://github.com/NullXX0/Superhuman-Homelander-Overhaul/releases/latest"><img src="images/homelander-banner.png" width="100%" alt="Superhuman — Homelander Overhaul"></a>

# Superhuman: Homelander Overhaul

**GTA VI on PC · Story mode · Windows x64 · Game build 1.0.2.1**

[**Download the complete mod**](https://github.com/NullXX0/Superhuman-Homelander-Overhaul/releases/download/v1.0.0-hl.15/Superhuman-Homelander-Overhaul-1.0.0-hl.15.zip) · [Release notes](https://github.com/NullXX0/Superhuman-Homelander-Overhaul/releases/tag/v1.0.0-hl.15)

[Showcase](#gameplay-showcase) · [Install](#install) · [What changed](#what-changed) · [Controls](#controls) · [How to fly](#how-to-fly) · [Troubleshooting](#troubleshooting) · [Credits](#credits-and-permissions)

Original [**Superhuman**](https://github.com/pbweb-studio/superhuman-mod) by **pbweb-studio** · Homelander Overhaul by [**NullXX0**](https://github.com/NullXX0)

</div>

Walk down the street, lift a car and fold its roof inward without leaving the ground. Then take off, fly low over traffic and watch the wake push cars and loose objects aside.

> [!TIP]
> **One ZIP includes all the mod files.** You don’t need to install the original Superhuman first. The Homelander skin is inside the ZIP and the powers work with or without it.

## Gameplay showcase

<div align="center">

<a href="https://youtu.be/zPXjxowAIjQ"><img src="images/loops/showcase.webp" width="832" alt="Watch Homelander use heat vision, crush a vehicle and fight above the clouds in GTA VI"></a>

[**▶ Watch the full video on YouTube**](https://youtu.be/zPXjxowAIjQ) · 2:07 · Contains graphic in-game violence

</div>

## Install

### Step 1 · Close the game and back up

Back up your saves and existing mods. You need a working PC setup for **game build 1.0.2.1**. This download contains the mod only. Keep the game and launcher closed until you finish copying files.

### Step 2 · Set up VISE

Already using [VISE](https://github.com/letilav0/VISE) with Luau and VFS support? Check the files below and skip to Step 3. The native plugins use the VISE 1.2.1 SDK.

1. Download the [VISE 1.2.1 Runner Bundle for Windows x64](https://github.com/letilav0/VISE/releases/download/v1.2.1/VISE-Runner-Bundle-1.2.1-windows-x64.zip).
2. Extract the **whole** bundle and double-click `Install-VISE.cmd` in the extracted folder.
3. Select the installation you actually play from. For VODKA, choose the folder with `vodka.exe`. If you use several builds, verify the path before continuing.
4. Check for `xinput1_4.dll` and `vise.ini` beside the executable and for `vise-luau.asi` and `vise-vfs.asi` inside `plugins`.

### Step 3 · Install Homelander Overhaul

**Updating from hl.12?** With the game closed, move the old `packages/control_powers` folder outside the game directory. Replace it with the same folder from the new ZIP. You can keep your skin, plugins and animations. Merging the two packages can leave extra files behind and cause VISE to skip the mod.

**Using an older skin?** Repeat [Step 4](#step-4--import-the-skin-or-keep-your-current-character) if you want the cape lining added in hl.10.

1. **Download** [Superhuman-Homelander-Overhaul-1.0.0-hl.15.zip](https://github.com/NullXX0/Superhuman-Homelander-Overhaul/releases/download/v1.0.0-hl.15/Superhuman-Homelander-Overhaul-1.0.0-hl.15.zip) and extract it to a temporary folder. GitHub’s automatic source archives omit the installable assets.
2. **Upgrading?** Move your existing `packages/control_powers` folder and any old `story_crush.asi` or `story_metal.asi` files outside the active installation. Both editions use the same package ID. Skip this step on a fresh install.
3. **Copy three folders** — `packages`, `mods` and `plugins` — into the folder containing `vise.ini`. Merge matching folders. Keep other mods intact.

<details>
<summary><strong>Check the folder layout</strong></summary>

```text
vise.ini                              from VISE
plugins/
    vise-luau.asi                     from VISE
    vise-vfs.asi                      from VISE
    story_crush.asi                   character damage
    story_metal.asi                   vehicle deformation and flybys
mods/stream/addon/
    cpw_*.zcd                         1,370 animation files
    cpl_part.zcd                      companion file
packages/control_powers/
    vise.mod.json
    scripts/main.luau
    scripts/lib/
    assets/controls.png               menu labels
    assets/soft/                      220 WAV files
```

If you see `packages/packages` or `mods/mods`, move the inner folder’s contents up one level. Leave `Optional` and `Superhuman` outside the game folder.

</details>

### Step 4 · Import the skin or keep your current character

Skip this step if you only want the powers.

Open **`Optional/Homelander.glb`** in [VicePeds](https://github.com/FrosttysBots/VicePeds), keep the model’s own skeleton and assign it to the **Jason** slot. Save the replacement and restart the game. The GLB contains Homelander and his textures. VicePeds builds the game-specific files on your PC.

<details>
<summary>Import settings used for the screenshots</summary>

The reference setup used VicePeds 1.0.6, the own-skeleton option, no second body fit and triangle targets of 32,000 / 17,000 / 6,500 for the three levels of detail. Importer versions may label these options differently. The release GLB carries the lining directly in the mesh so the standard importer can build it. The replacement targets Jason only.

</details>

### Step 5 · Start story mode

Launch the game as usual, load a save as Jason and step outside. Holster your weapon and hold **Q** for heat vision. Press **K** to take off, then hold **Left Ctrl** to land. Your powers stay active on foot.

[![Homelander hovering above the downtown skyline and port of Vice City](images/homelander-vice-city.png)](images/homelander-vice-city.png)

## What changed

[Superhuman](https://github.com/pbweb-studio/superhuman-mod) already includes six-speed flight, aerial combat, laser vision, telekinesis, bullet shielding, speed running, underwater travel and midair vehicle boarding. This fork extends those systems.

| Area | Homelander Overhaul |
| --- | --- |
| Controls | Press **F5** or **View + D-pad Right** on foot to change keyboard, mouse and gamepad bindings. |
| On foot | Use powers before takeoff and after landing. Upper-body poses let you walk during a grab, lift or thunderclap. Gunfire no longer makes the player flinch or step back on foot. When you blow up a car with heat vision, active ground protection now stays on through the explosion and its shockwave. Some blasts can still push you. |
| Neck grabs | Walk with a target, punch, charge a throw or focus heat vision on their head. Release the target without taking off. |
| Heat vision | The beams widen and intensify as you hold the button. The mod checks the eye positions again immediately before drawing each frame to reduce drift during movement. |
| NPC damage | Heat vision can sever the limb it hits. Crushing a suspended NPC can affect multiple limbs through the game’s damage system. |
| Vehicle crush | Up to 24 stages compress the roof, front, rear and sides of a supported vehicle in midair. Glass breaks and tires burst as the body folds. Results vary by vehicle, especially for aircraft. |
| Flight wake | Fast, low passes push cars and loose props aside and can break glass or destructible scenery. The effect depends on speed and proximity. |
| Sound and dialogue | Flight, impact and laser effects plus 13 voice clips. Wind, heat vision and charging sounds dip during dialogue. |
| Character | A fitted Homelander model with adjusted skin weights, hair, suit and a cape lined on the inside. The skin is optional and requires a separate import step. |

### Voice reactions

Five short edits of the existing recordings join the eight original clips in **hl.3**. Catch bullets with the shield and fire them back for a chance to hear “I’m smarter.” Finish crushing a car and you might hear “I’m stronger” or a chuckle. A heavy landing can trigger a short boast. The full speech is reserved for three distinct kill events within 12 seconds.

Reactions are randomized. Allow 16–26 seconds between lines. The same clip has a 100-second cooldown, and related cuts share a shorter cooldown. The neck-grab taunt ends when the grip breaks or turns into a rescue. Cutscenes suppress dialogue.

## Controls

### Change your bindings

Stand on foot, release any active power and press **F5** or **View + D-pad Right** on Xbox. The game keeps running while you edit. Choose a quiet spot.

| Action | Keyboard | Xbox |
| --- | --- | --- |
| Select a row and device | Arrow keys | D-pad |
| Start listening | Enter | A |
| Clear the selected binding | Delete | X |
| Reset everything | Home, then Enter | Y, then A |
| Close the menu | F5 | B |

After selecting a binding, release the menu button. Press a key, mouse button or controller button in the selected column, then let go. For a shortcut, hold two buttons together before releasing them. Press **Esc** or **F5** to cancel capture. VISE saves each accepted change automatically. If another power uses the same binding in the same mode, clear that binding first.

**Exiting stores with B?** Select **Uppercut** in the Gamepad column and press **X** to clear it. You can still hold **B** to descend in flight. Ground punches and neck grabs also have their own gamepad slots, initially off.

<details>
<summary>Preview the controls menu</summary>

![Controls menu with keyboard, mouse and gamepad bindings](images/controls-preview.png)

</details>

The tables below show the defaults. Some actions share an input depending on what you are holding. Analog steering stays on the left stick. The menu edits the mod only. The game and launcher may still use the same key.

### On foot

Start unarmed, away from cover and with the weapon wheel closed. **You do not have to press K to activate powers.** Keep walking with WASD while using the upper-body gestures.

| Action | Keyboard and mouse | Xbox controller |
| --- | --- | --- |
| Heat vision | Hold **Q** to build power | Hold **RB** |
| Super punch | Tap **F** at close range | Unbound by default |
| Uppercut | Hold **R** near a target | Hold **B** |
| Neck grab / let go | Tap **G**, tap again to release | Unbound by default |
| Lift a target | Hold **right mouse** | Hold **LT** |
| Throw a lifted target | While lifting, press **left mouse** | **LT** + **RT** |
| Crush a lifted target | Keep holding **right mouse**, then hold **C** | Keep holding **LT**, then hold **R3** |
| Thunderclap | With empty hands, hold and release **left mouse** | Hold and release **RT** |
| Catch bullets / send them back | Empty hands, hold **C**, then press **left mouse** | Hold **R3**, then press **RT** |
| Speed run | Double-tap **Left Ctrl**, hold the second press and move forward with **W** | Double-click **L3**, hold the second click and push forward |

**While holding someone by the neck on foot** — Move with **WASD**, tap **F** to strike, or hold **Q** to focus heat vision on the held target’s head. To throw, aim at the destination, hold **left mouse** to wind up and release. Press **G** again to let go.

**Why C sometimes raises a shield** — The mod checks what you’re holding when you first press **C** or **R3**. Wait until the target is floating, then press and hold crush. If you pressed too early, release just the crush button and press it again.

You can assign separate ground and aerial buttons for grab and punch. **LB** and **X** are their flight controls. **L3** and **R3** mean clicking the left or right stick.

### How to fly

Tap jump, then quickly press it again and **hold the second press**. On a keyboard you can also press **K** to take off.

| Action | Keyboard and mouse | Xbox controller |
| --- | --- | --- |
| Take off | **K** or double-tap **Space** and hold | Double-tap **A** and hold |
| Steer | **WASD** and mouse | Left stick and camera |
| Increase speed | Tap **Left Shift** once per gear | Click **L3** once per gear |
| Climb / descend | **Space** / **Left Ctrl** | **A** / **B** |
| Brake | **S** | Pull the left stick back |
| Land | Hold **Left Ctrl** to touchdown | Hold **B** to touchdown |
| Exit a vehicle into flight | **K** | Double-tap **A** and hold |

The six speed settings are **42, 72, 118, 190, 300 and 450 m/s**. Start low and slow near buildings. At top speed the game may struggle to stream dense streets.

### In the air

| Action | Keyboard and mouse | Xbox controller |
| --- | --- | --- |
| Lift / throw | Hold **right mouse**, then **left mouse** | Hold **LT**, then **RT** |
| Crush | While lifting, hold **C** | While lifting, hold **R3** |
| Heat vision / punch | Hold **Q** / tap **F** | Hold **RB** / tap **X** |
| Neck grab / carry in both arms | Tap / hold **G** | Tap / hold **LB** |
| Thunderclap | Empty hands, **left mouse** | Empty hands, **RT** |
| Bullet shield / return fire | Hover, hold **C**, then **left mouse** | Hover, hold **R3**, then **RT** |
| Ground slam | Aim at open ground below 14 m and press **Z** | **Y** |
| Board a vehicle | Look at the vehicle and press **Z** | **Y** |

<details>
<summary><strong>Original Superhuman flight diagrams and gameplay clips</strong></summary>

These are pbweb-studio’s original flight references. The tables above cover the extra controls in this fork.

![Takeoff and acceleration](images/how-to-fly.jpg)
![Flight controls on a controller](images/controls-gamepad.png)
![Flight controls on keyboard and mouse](images/controls-keyboard.png)

| Flight | Telekinesis |
| --- | --- |
| ![Superhuman flight](images/loops/flight.webp) | ![Lifting vehicles](images/loops/telekinesis.webp) |
| **Speed run** | **Aerial combat** |
| ![Speed running](images/loops/run.webp) | ![Aerial combat](images/loops/fight.webp) |

</details>

## Things to try first

- **Street test** — Lift a parked sedan with right mouse, walk around it and hold **C**. Watch the roof and both ends as the pressure builds.
- **Low pass** — Fly parallel to a row of parked cars. Repeat a little faster and compare how nearby cars and props react.
- **Shield test** — Hover with empty hands, hold **C** to catch incoming fire and left-click to send it back.
- **Air chase** — Catch up to a helicopter and press **Z** while looking at it. Use **K** to fly out again.

## Troubleshooting

Open `vise.log` beside the game executable. Search for the short messages below.

| Symptom | What to check |
| --- | --- |
| Skin shows up but powers are missing | If `vise.log` says `the package has more than 256 files`, replace the entire `packages/control_powers` folder with the one from hl.15. The clean package contains 254 files. Keep backups outside `packages`. |
| F5 does nothing | Stand still on foot and wait a moment after releasing your last power. Check for `controls15:` in `vise.log` and verify `assets/controls.png` is inside `packages/control_powers`. |
| No powers | Look for `control: ready`. Check `packages/control_powers/vise.mod.json` and `plugins/vise-luau.asi`. If the log is missing, verify that VISE loads from this installation. |
| Flight works but the body is stiff | Check `plugins/vise-vfs.asi` and the `cpw_*.zcd` files in `mods/stream/addon`. Restore **mods** from the complete ZIP and restart. Other animation packs can compete for slots. |
| Jump only jumps | Hold the second press within half a second of the first. Try **K** outdoors, away from menus and cutscenes. |
| Ground powers do nothing | Holster weapons, step out of cover, close the weapon wheel and stop climbing or jumping. Story characters are protected from grabs by default. |
| A key also triggers cover, zoom or vehicle entry | The scripts suppress competing actions during powers. A custom input profile can still conflict. Rebind the conflicting game action if needed. No launcher key map is included. |
| An explosion still pushes me | Look for `impact12:` in `vise.log`. Include the nearby lines and mention whether you were standing still, moving or just landing when the car exploded. |
| Cars lose glass but the body stays intact | Look for `metal11: 1.0.2.1 verified, vehicle cells ready`. Try a regular car and hold crush through the full sequence. Some vehicle bodies support little deformation. |
| Character damage is missing | Look for `crush6: 1.0.2.1 verified, grip and laser ready`. Confirm the game build and both plugin locations. |
| Powers work but Jason looks unchanged | Import `Optional/Homelander.glb` with VicePeds, choose the Jason slot and restart. Copying the GLB into the game folder alone will not apply it. |
| No sounds | Check `packages/control_powers/assets/soft`. Dialogue is event-based and has cooldowns, so repeating an action won’t trigger a line every time. |

When reporting a problem, include your game build, VISE version, whether you were grounded or flying, the buttons you pressed and only the relevant log lines. Remove personal paths first.

## Update or remove

- **Update** — Close the game, back up the old files, move the previous `control_powers` folder out of the active installation and copy the three folders from the latest complete release. The optional skin is unchanged since hl.10.
- **Remove** — Move `packages/control_powers`, `plugins/story_crush.asi` and `plugins/story_metal.asi` out of the installation. If you also want to remove Superhuman’s animations, move only `cpw_*.zcd` and `cpl_part.zcd` out of `mods/stream/addon`. Keep them if you’re returning to the original Superhuman.
- **Restore the character** — Use VicePeds to restore Jason. Restore any older mod files from your backup.

## Source and builds

The [Luau scripts](src/scripts) and [VISE manifest](src/vise.mod.json) use upstream’s layout. The manifest retains the Superhuman 1.0.0 identifier and version for compatibility. The release tag identifies the overhaul. See [native](native/README.md) for build instructions and the source for both plugins.

### Package limit

The release bundles eight movement modules into `motion.luau` to stay under the VISE limit of 256 files. The source tree keeps the modules separate for editing. Use the complete ZIP to play.

To rebuild the package from the repository root with Python 3, point [the bundler](tools/bundle.py) at the extracted audio folder and a new output path outside the game. For example, with the ZIP extracted into `release`, run the following command.

```sh
python tools/bundle.py release/packages/control_powers/assets/soft build/control_powers
```

The bundler checks file count, total size, script size, imports and audio count before writing the package.

## Credits and permissions

**Superhuman** — Copyright © 2026 the author of Superhuman. [pbweb-studio](https://github.com/pbweb-studio/superhuman-mod) created the original gameplay systems, scripts, animation work and sound design. The original [terms of use](LICENSE.txt) and [third-party notices](THIRD-PARTY.txt) remain in place. The author allows personal changes and gameplay videos, and requires written permission to redistribute a modified copy.

### Code and tools

- [Superman-GTA6](https://github.com/iDannyMZ/Superman-GTA6/blob/8813addddbd7376bf8d6135ac0ac282d363ce5ba/source/packages/superman/scripts/main.luau#L545-L567) by iDannyMZ provided the reference for the on-foot reaction flags and task checks.
- [VISE](https://github.com/letilav0/VISE) by letilav0 runs the mod’s Luau scripts and native plugins.
- [OverkillVI v2.0.0](https://github.com/WinterMeat/OverkillVI/blob/v2.0.0/overkill_core.hpp) by WinterMeat supplied part of the dismemberment interface adapted for [story_crush](native/crush) under [GPLv3](native/crush/LICENSE). The original research is credited to fxceless / bbc-mods.
- [VicePeds](https://github.com/FrosttysBots/VicePeds) by FrosttysBots and [ViceHook and vicerpf](https://github.com/0x000NULL) by Ethan Aldrich supported the character import and loading workflow.
- The flight diagrams, clips and animation files come from pbweb-studio’s Superhuman 1.0.0. The original project credits [Riptide](https://github.com/Dev-gu/Riptide), [Kerosene](https://github.com/ACDevkit/Kerosene) and [NVIDIA Kimodo](https://github.com/nv-tlabs/kimodo). See the [upstream credits](https://github.com/pbweb-studio/superhuman-mod#credits-and-licence) for details.

### Character and audio

- [Homelander SWEP (EAJ)](https://steamcommunity.com/sharedfiles/filedetails/?id=3713773315) by paradise77, Капрал Клиторчук and ☦MrKomem☦ supplied the starting model and some recordings. EAJ credits [Bread’s Homelander port](https://steamcommunity.com/sharedfiles/filedetails/?id=3005565357), which credits Activision and Infinity Ward for the model and textures.
- [Homelander SWEP](https://steamcommunity.com/sharedfiles/filedetails/?id=3720595282) and [The Boys Base](https://steamcommunity.com/sharedfiles/filedetails/?id=3723540354) by Zenius07 supplied voice clips and sound effects.
- [Homelander SFX & HUD](https://www.gta5-mods.com/misc/homelander-sfx-hud) by Zay_116 supplied additional audio.

Each contribution retains its own terms. No endorsement by pbweb-studio, Rockstar Games, Take-Two Interactive or the rights holders of *The Boys* is implied.
