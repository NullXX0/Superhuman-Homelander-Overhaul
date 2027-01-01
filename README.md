# Superhuman: Homelander Overhaul

**Original mod — [Superhuman](https://github.com/pbweb-studio/superhuman-mod) by [pbweb-studio](https://github.com/pbweb-studio).**  
**Homelander adaptation — [NullXX0](https://github.com/NullXX0).** Independent single-player prototype for GTA VI on PC.

Walk up to a car, lift it off the road, and watch the roof fold as the front and rear buckle inward. Take off down the street and the air in your wake pushes parked cars and loose objects aside.

> [!IMPORTANT]
> This fork documents a local prototype built on Superhuman v1.0.0. The `src` directory contains the original Superhuman code. There is no Homelander download here. The modified scripts, native plugins, character files and audio remain local pending permission to distribute them.

[Original installation guide](https://github.com/pbweb-studio/superhuman-mod#install) · [Original controls](https://github.com/pbweb-studio/superhuman-mod#controls) · [Credits](#credits-and-permissions)

## What changed

Superhuman already provides flight, telekinesis, laser vision, super speed and aerial combat. The overhaul builds on those systems and lets you use the powers while walking.

| Feature | Changes in the local build |
| --- | --- |
| Character | A Homelander model fitted to Jason’s skeleton, with adjusted skin weights and multiple levels of detail. |
| On-foot powers | Use laser vision, punches, thunderclaps, telekinesis and neck grabs without taking off. Upper-body poses let you keep walking while holding a target. |
| Heat vision | Hold the beam to build power and widen it. A grab lets you focus both beams on the held target. The renderer samples the head pose again just before drawing the beams. |
| NPC damage | Laser hits can sever the limb they strike. Crushing a held NPC can affect several limbs through the game’s own damage system. |
| Vehicle crush | Progressive deformation compresses the roof, front, rear and sides of supported vehicles while they are suspended in the air. |
| Supersonic flight | Fast passes disturb nearby vehicles and movable props. The wake can break glass and destructible objects along the flight path. |
| Sound and dialogue | Reworked flight, impact and laser effects. Voice reactions respond to events such as takeoff, a successful grab or a streak of kills. Cooldowns limit repetition and prevent overlapping lines. |

### Controls in the prototype

| Input | Action |
| --- | --- |
| **Q** | Hold for heat vision |
| **F** | Super punch on foot |
| **G** | Grab a nearby person by the neck |
| **Right mouse button** | Hold a target with telekinesis |
| **Hold C** | Crush a suspended target |
| **K** | Toggle flight |

The native damage and vehicle plugins target game build **1.0.2.1**. Vehicle deformation varies by model. The character replacement was fitted for Jason. Support for other game builds and Lucia is unverified.

## Collaboration

I’d like to work with pbweb-studio on bringing the gameplay improvements back to Superhuman. A useful starting point would be the on-foot controls and upper-body animation changes. Those can be reviewed separately from the character, recordings and version-specific plugins.

## Credits and permissions

**Superhuman** — Copyright © 2026 the author of Superhuman. [pbweb-studio](https://github.com/pbweb-studio/superhuman-mod) created the original gameplay systems, scripts, animation work and sound design. The original [terms of use](LICENSE.txt) and [third-party notices](THIRD-PARTY.txt) remain in place. The author allows personal changes and gameplay videos, and requires written permission to redistribute a modified copy.

### Code and tools

- [VISE](https://github.com/letilav0/VISE) by letilav0 runs the mod’s Luau scripts and native plugins.
- [OverkillVI v2.0.0](https://github.com/WinterMeat/OverkillVI/blob/v2.0.0/overkill_core.hpp) by WinterMeat supplied part of the dismemberment interface adapted for the local plugin under GPLv3. The original research is credited to fxceless / bbc-mods.
- [VicePeds](https://github.com/FrosttysBots/VicePeds) by FrosttysBots and [ViceHook and vicerpf](https://github.com/0x000NULL) by Ethan Aldrich supported the character import and loading workflow.
- The original project credits [Riptide](https://github.com/Dev-gu/Riptide), [Kerosene](https://github.com/ACDevkit/Kerosene) and [NVIDIA Kimodo](https://github.com/nv-tlabs/kimodo). See the [upstream credits](https://github.com/pbweb-studio/superhuman-mod#credits-and-licence) for details.

### Character and audio sources used locally

- [Homelander SWEP (EAJ)](https://steamcommunity.com/sharedfiles/filedetails/?id=3713773315) by paradise77, Капрал Клиторчук and ☦MrKomem☦ supplied the starting model and some recordings. EAJ credits [Bread’s Homelander port](https://steamcommunity.com/sharedfiles/filedetails/?id=3005565357), which credits Activision and Infinity Ward for the model and textures.
- [Homelander SWEP](https://steamcommunity.com/sharedfiles/filedetails/?id=3720595282) and [The Boys Base](https://steamcommunity.com/sharedfiles/filedetails/?id=3723540354) by Zenius07 supplied voice clips and sound effects.
- [Homelander SFX & HUD](https://www.gta5-mods.com/misc/homelander-sfx-hud) by Zay_116 supplied additional audio.

These credits identify the sources used in the prototype. Each contribution retains its own terms. No endorsement by pbweb-studio, Rockstar Games, Take-Two Interactive or the rights holders of *The Boys* is implied.
