# Native VISE plugins

These are two separate Windows x64 plugins for story mode on game build 1.0.2.1. Both communicate with the Luau package through VISE events.

- **story_crush** handles targeted limb hits and damage to held characters. Its game interface adapts code from [WinterMeatâ€™s OverkillVI v2.0.0](https://github.com/WinterMeat/OverkillVI/blob/v2.0.0/overkill_core.hpp), with original research credited to fxceless / bbc-mods. NullXX0 adapted this interface for Superhuman on 2027-01-01. The plugin, its source in crush/ and its build instructions are provided under [GPLv3](crush/LICENSE), without warranty.
- **story_metal** applies staged deformation to supported vehicles and handles the flight wake. Its source is in metal/.

## Build

Install MSVC with C++20 support and the Windows SDK. Get the [VISE 1.2.1 SDK headers](https://github.com/letilav0/VISE/tree/v1.2.1/sdk/include). In an x64 Native Tools Command Prompt, open this directory and run

    build.cmd "path\to\VISE\sdk\include"

The path must contain vise_game.hpp and vise_natives.hpp. The script builds both plugins in build/. Only the two .asi files go into the VISE plugins folder. Close the game before replacing them.

The build uses the [VISE SDK under the MIT license](VISE-LICENSE.txt). VISE is a separate dependency. The GPL terms for story_crush do not grant redistribution rights to Superhuman, the recordings or the character model.
