<div align="center">

<img src="media/loading.gif">

**A from-scratch Vulkan renderer and small first-person engine, with a built-in level editor.**

<br>

![C++20](https://img.shields.io/badge/C%2B%2B-20-00599C?style=for-the-badge&logo=cplusplus&logoColor=white)
![Vulkan](https://img.shields.io/badge/Vulkan-1.3-AC162C?style=for-the-badge&logo=vulkan&logoColor=white)
![Slang](https://img.shields.io/badge/Shaders-Slang-7B61FF?style=for-the-badge)
![CMake](https://img.shields.io/badge/CMake-3.22+-064F8C?style=for-the-badge&logo=cmake&logoColor=white)
![macOS](https://img.shields.io/badge/macOS-MoltenVK-000000?style=for-the-badge&logo=apple&logoColor=white)
![Status](https://img.shields.io/badge/status-in%20development-F59E0B?style=for-the-badge)

<br>

<img src="media/black_glass_ad.gif" alt="Black Glass rendering a concept car" width="860">

</div>

<br>

## What is it

Black Glass is a physically based renderer written directly against Vulkan, grown into a small first-person engine. You can build a level in the editor, light it, then press a key and walk around inside it.

There is no engine framework underneath: windowing, memory, descriptors, passes and shaders are all in plain view. That also makes it a **template to start from**. Clone it, load your own glTF models, then cut it down or build on top of it.

<br>

<div align="center">
<img src="media/glass.gif" alt="Flying through the car's glass roof" width="860">
<br>
<sub>Real transmission: the camera looks through the glass roof into the cabin.</sub>
</div>

<br>

<div align="center">
<img src="media/rooftop.gif" alt="Panning across a white rooftop city" width="860">
<br>
<sub>Rooftop city: a level built entirely from brushes, included as <code>rooftop_city</code>.</sub>
</div>

<br>

## Features

### Rendering

| | |
|---|---|
| **Lighting** | GGX PBR, image-based lighting, clearcoat, directional shadows, point and spot lights |
| **Atmosphere** | Light shafts from the sun or moon, with density, tint and quality saved per level |
| **Glass** | Transmission and sorted alpha blending |
| **Post** | HDR pipeline, 4x MSAA where supported, bloom, SSAO, ACES / AgX / Khronos Neutral tonemapping |
| **Scene** | glTF loading, large scenes such as Sponza, glossy floor reflections |

<br>

<div align="center">
<img src="media/light_shafts.gif" alt="Moonlight falling through a skylight onto a staircase" width="860">
<br>
<sub>Light shafts: moonlight falls through a skylight in <code>dark_building</code>.</sub>
</div>

<br>

<div align="center">
<img src="media/glow.gif" alt="Glowing screens and lamps in dark rooms" width="860">
<br>
<sub>Glowing brushes: lamps, screens and light strips, paired with point and spot lights.</sub>
</div>

<br>

### Level editor

| | |
|---|---|
| **Brushes** | Box, ramp, stairs, wedge and cylinder, drawn in the viewport with built-in or imported textures and an optional glow |
| **Placement** | Models, lights and player spawns, with move and rotate gizmos and grid snapping |
| **Editing** | Undo / redo, copy / paste, box select, groups, hide and lock |
| **Views** | Perspective, top, front and right |
| **Levels** | Saved as JSON, with autosave and crash recovery |

### Walk mode

| | |
|---|---|
| **Movement** | Walk, sprint and jump, with fixed-timestep physics and interpolation |
| **Collision** | Brushes and solid models, including slopes and stairs |
| **Camera** | Head bob, landing dip, lean and sprint field of view |

### Tooling

Dear ImGui panels, a searchable model library, runtime debug views and VMA memory allocation.

<br>

<div align="center">
<img src="media/selection_test.gif" alt="Selection test" width="860">
<br>
<sub>Selection: The selection tool in action.</sub>
</div>

<br>


## Quick start

You need the Vulkan SDK (for `slangc` 1.3.296.0 or newer), GLFW and CMake 3.22 or newer. Development happens on macOS through MoltenVK.

```bash
./build.sh
./build/black_glass
```

`build.sh` makes a clean Debug build: it deletes `build/` first, and archives a copy of each binary in `oldBuilds/`. Run from the repository root so your saved render settings are picked up.

Models are read from `src/assets/`. Open the **Model library** panel to import one, then place it in the scene. To try a level, choose **Open level** in the File menu, then press `P` to walk around it.

<br>

## Controls

### General

| Input | Action |
|---|---|
| Hold **right mouse** + `W A S D` | Fly the camera (`Space` up, `Shift` down) |
| `Tab` | Capture or release the mouse; leaves walk mode |
| `P` / `Shift`+`P` | Walk from the player spawn / from the camera |
| `F1` | Hide the UI |
| `0`-`9` | Debug views (`0` is the final image) |
| `=` / `-` | Exposure up / down |
| `Esc` | Quit (asks first) |

### Walk mode

| Input | Action |
|---|---|
| `W A S D` | Move |
| `Shift` | Sprint |
| `Space` | Jump |
| `P` or `Tab` | Return to the editor |

### Editor

`Ctrl` works in place of `Cmd`.

| Input | Action |
|---|---|
| **Left click** | Select, or place the ghost preview |
| **Drag** / **Scroll** | Move a selection / rotate it |
| `Alt` + **drag** | Move a selection vertically |
| `B` / `V` | Draw brush / select tool |
| `T` / `G` | Toggle the move gizmo / grid |
| `R` | Rotate the selection |
| `L` | Add a light |
| `F` / `F2` | Focus / rename the selection |
| `F3` `F4` `F5` `F6` | Top, front, right and perspective views |
| `Cmd`+`Z` / `Cmd`+`Shift`+`Z` | Undo / redo |
| `Cmd`+`C` / `X` / `V` / `D` | Copy / cut / paste / duplicate |
| `Cmd`+`G` / `Cmd`+`Shift`+`G` | Group / ungroup |
| `Cmd`+`A` / `Cmd`+`S` | Select all / save |
| `Delete` or `Backspace` | Remove the selection |

<br>

## Finding your way around

| Path | What is there |
|---|---|
| `src/initBlackGlass.cpp` | Window, input callbacks and main loop |
| `src/BlackGlass.h` | The central class that owns the renderer state |
| `src/initVulkan.cpp` | Startup, in order |
| `src/Vulkan/` | Renderer, scene and walk mode, roughly one file per concern |
| `src/Editor/` | Level editor, separated from Vulkan by the `EditorHost` interface |
| `src/shaders/` | Slang shaders, compiled during the build |
| `src/assets/levels/` | Example levels |

<br>

<div align="center">
<sub>Built with Vulkan, GLFW, GLM, tinygltf, stb_image, Dear ImGui and VMA.</sub>
</div>
