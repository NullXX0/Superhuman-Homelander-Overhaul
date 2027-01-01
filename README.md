# Superhuman: Homelander Overhaul

**Original mod — [Superhuman](https://github.com/pbweb-studio/superhuman-mod) by [pbweb-studio](https://github.com/pbweb-studio).**

**Homelander adaptation — [NullXX0](https://github.com/NullXX0).** A single-player mod for GTA VI on PC.

Walk up to a car, lift it off the road, and watch the roof fold as the front and rear buckle inward. Take off down the street and the air in your wake pushes parked cars and loose objects aside.

**[Download the mod and optional skin](https://github.com/NullXX0/Superhuman-Homelander-Overhaul/releases/tag/v1.0.0-hl.1)** · [Install](#install) · [Controls](#controls) · [Credits](#credits-and-permissions)

> [!IMPORTANT]
> Use this in story mode on build **1.0.2.1**. The gameplay ZIP includes the scripts, sound pack and two native plugins. The Jason replacement is a separate GLB file. You supply your own game, runtime, VISE and character importer.

## What changed

Superhuman already provides flight, telekinesis, laser vision, super speed and aerial combat. The overhaul builds on those systems and lets you use the powers while walking.

| Feature | What you can do |
| --- | --- |
| Character | A Homelander model fitted to Jason’s skeleton, with adjusted skin weights and multiple levels of detail. |
| On-foot powers | Use laser vision, punches, thunderclaps, telekinesis and neck grabs without taking off. Upper-body poses let you keep walking while holding a target. |
| Heat vision | Hold the beam to build power and widen it. A grab lets you focus both beams on the held target. The renderer samples the head pose again just before drawing the beams. |
| NPC damage | Laser hits can sever the limb they strike. Crushing a held NPC can affect several limbs through the game’s own damage system. |
| Vehicle crush | Progressive deformation compresses the roof, front, rear and sides of supported vehicles while they are suspended in the air. |
| Supersonic flight | Fast passes disturb nearby vehicles and movable props. The wake can break glass and destructible objects along the flight path. |
| Sound and dialogue | Reworked flight, impact and laser effects. Voice reactions respond to events such as takeoff, a successful grab or a streak of kills. Cooldowns limit repetition and prevent overlapping lines. |

## Install

1. Close the game. Back up your saves and any existing mod files. Use [VISE](https://github.com/letilav0/VISE) with native plugin support. The two plugins were built against the 1.2.1 SDK for Windows x64.
2. Download **Superhuman-Homelander-Overhaul-1.0.0-hl.1.zip** from [Releases](https://github.com/NullXX0/Superhuman-Homelander-Overhaul/releases/tag/v1.0.0-hl.1). GitHub’s automatic source archives omit the audio and compiled plugins.
3. If you use the original Superhuman, move `packages/control_powers` outside the active packages folder first. Both editions use the same package ID. Keep a copy of any existing `story_crush.asi` and `story_metal.asi` outside the plugins folder too.
4. Copy the ZIP’s **packages** and **plugins** folders into your VISE installation alongside the matching folders. Check the layout below. Leave the documentation and native source outside the game folder.

```text
packages/control_powers/
    vise.mod.json
    scripts/main.luau
    scripts/lib/…
    assets/soft/…
plugins/
    story_crush.asi
    story_metal.asi
```

Start story mode as Jason, put away your weapon and hold **Q** on foot. If the powers work but vehicle deformation or limb damage does not, check that VISE loaded both plugins and that your game build matches. Deformation depends on the vehicle’s damage model.

### Optional Jason replacement

Download **Homelander-Jason.glb** from the same release. The model and textures are in one file. Import it with [VicePeds](https://github.com/FrosttysBots/VicePeds) and assign it to **Jason**. Preserve the model’s skeleton. The reference setup used VicePeds 1.0.6 with its own-skeleton option, no second body fit and LOD triangle targets of 32,000 / 17,000 / 6,500. Importer versions can expose different options. Let the importer build the character files locally, then restart the game. Lucia has not been tested.

To uninstall, close the game, remove the package and both plugins listed above, restore any previous versions and use VicePeds to restore Jason if you installed the skin.

## Controls

| Input | Action |
| --- | --- |
| **Q** | Hold for heat vision |
| **F** | Super punch on foot |
| **G** | Grab a nearby person by the neck |
| **Right mouse button** | Hold a target with telekinesis |
| **Hold C** | Crush a suspended target |
| **K** | Toggle flight |

Start on foot, unarmed and out of cover. The weapon wheel, jumping and some movement transitions can interrupt powers. If **F**, **Q** or **C** also triggers a regular game action, rebind that action in your input settings. The download leaves your input profile alone.

## Source and builds

The [Luau scripts](src/scripts) and [VISE manifest](src/vise.mod.json) use upstream’s layout. The manifest retains the Superhuman 1.0.0 identifier and version for compatibility. The release tag identifies the overhaul. See [native](native/README.md) for build instructions and the source for both plugins.

## Collaboration

I’d like to work with pbweb-studio on bringing the gameplay improvements back to Superhuman. A useful starting point would be the on-foot controls and upper-body animation changes. Those can be reviewed separately from the character, recordings and version-specific plugins.

## Credits and permissions

**Superhuman** — Copyright © 2026 the author of Superhuman. [pbweb-studio](https://github.com/pbweb-studio/superhuman-mod) created the original gameplay systems, scripts, animation work and sound design. The original [terms of use](LICENSE.txt) and [third-party notices](THIRD-PARTY.txt) remain in place. The author allows personal changes and gameplay videos, and requires written permission to redistribute a modified copy.

### Code and tools

- [VISE](https://github.com/letilav0/VISE) by letilav0 runs the mod’s Luau scripts and native plugins.
- [OverkillVI v2.0.0](https://github.com/WinterMeat/OverkillVI/blob/v2.0.0/overkill_core.hpp) by WinterMeat supplied part of the dismemberment interface adapted for [story_crush](native/crush) under [GPLv3](native/crush/LICENSE). The original research is credited to fxceless / bbc-mods.
- [VicePeds](https://github.com/FrosttysBots/VicePeds) by FrosttysBots and [ViceHook and vicerpf](https://github.com/0x000NULL) by Ethan Aldrich supported the character import and loading workflow.
- The original project credits [Riptide](https://github.com/Dev-gu/Riptide), [Kerosene](https://github.com/ACDevkit/Kerosene) and [NVIDIA Kimodo](https://github.com/nv-tlabs/kimodo). See the [upstream credits](https://github.com/pbweb-studio/superhuman-mod#credits-and-licence) for details.

### Character and audio

- [Homelander SWEP (EAJ)](https://steamcommunity.com/sharedfiles/filedetails/?id=3713773315) by paradise77, Капрал Клиторчук and ☦MrKomem☦ supplied the starting model and some recordings. EAJ credits [Bread’s Homelander port](https://steamcommunity.com/sharedfiles/filedetails/?id=3005565357), which credits Activision and Infinity Ward for the model and textures.
- [Homelander SWEP](https://steamcommunity.com/sharedfiles/filedetails/?id=3720595282) and [The Boys Base](https://steamcommunity.com/sharedfiles/filedetails/?id=3723540354) by Zenius07 supplied voice clips and sound effects.
- [Homelander SFX & HUD](https://www.gta5-mods.com/misc/homelander-sfx-hud) by Zay_116 supplied additional audio.

Each contribution retains its own terms. No endorsement by pbweb-studio, Rockstar Games, Take-Two Interactive or the rights holders of *The Boys* is implied.
