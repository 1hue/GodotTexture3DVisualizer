![Godot Texture3D Visualizer](/assets/images/hero-sm.webp)

**Demo:** https://1hue.dev/demos/godot-texture3d-visualizer/

**Godot Asset Store:** https://store.godotengine.org/asset/1hue/texture3d-visualizer/

<br>

**Q:** _How?_<br>
**A:** Raymarching

**Q:** _Why?_<br>
**A:** Use cases include clouds, space nebulae (still clouds), science game visualizations (clouds of particles). Gasses, liquids. Anything volumetric and limited in size.

**Q:** _Why not just a regular shader, and skip the 3D textures?_<br>
**A:** This _is_ a regular shader. Think of the texture like storage space in 3D.

**Q:** _Isn't that what meshes are for?_<br>
**A:** A mesh is a point cloud (vertices) joined together by flat surfaces (faces). Instead, this lets you define a contiguous mass of any shape or form in 3D space.

**Q:** _Why not just [GPUParticles3D](https://docs.godotengine.org/en/stable/classes/class_gpuparticles3d.html)?_<br>
**A:** For individual points and trails, yes. For anything that needs to form a contiguous mass, Texture3D.

**Q:** _What about [CompositorEffects](https://docs.godotengine.org/en/stable/tutorials/rendering/compositor.html)?_<br>
**A:** For global effects like clouds, yes. For limited size objects, Texture3DVisualizer. You get the performance benefits of [GeometryInstance3D](https://docs.godotengine.org/en/stable/classes/class_geometryinstance3d.html) - free frustum culling, visibility range, etc.

**Q:** _Aren't 3D textures like super expensive?_<br>
**A:** Past a certain resolution, yes. But 256px³ RGBA8 is only 64MB. Rendering it is the cost of sampling at each raymarching step. And steps here are tied to the resolution, up to 1.73x for diagonals inside the cube. Plus however much screen space the texture takes up.

**Q:** _But for real, what would I use it for?_<br>
**A:** Some cool compute shaders inspired by real world physics. Subatomic particle visualizations and stuff. A hologram that shows a nebula with enemy blips or a virus spreading. Use [Texture3DRD](https://docs.godotengine.org/en/stable/classes/class_texture3drd.html).

**Q:** _Give me an actual game idea._<br>
**A:** Little Bobby and the lost tau neutrinos.

<br />

## Overview

Render and visualize 3-dimensional textures.

The shader raymarches (walks in a certain direction) through the 3D texture based on camera angle, and projects the gathered colours onto the surface of the cube that you're looking at.

The texture could be loaded from file or it could be a [Texture3DRD](https://docs.godotengine.org/en/stable/classes/class_texture3drd.html) created on the GPU.

For the demo, a [NoiseTexture3D](https://docs.godotengine.org/en/stable/classes/class_noisetexture3d.html) is used.

<br />

## Features

- **Lean**
  - Written with performance in mind. No unnecessary math, no slop.

- **Any size**
  - Just use `scale` to stretch to desired dimensions - the shader adapts.
  - Note that the mesh itself needs to be `1x1x1m`.

- **LOD support**

  - When mipmaps are present, raymarching and sampling the texture at the specified mipmap level is fully supported.
  - Note that Godot's noise textures don't automatically produce mipmaps, as of v4.8.

- **Dynamic raymarching**

  - For each fragment, a `64px³` texture is sampled around `64` steps, up to `1.73x` at the cube's longest diagonals (corner to corner inside the cube).
  - Early exits once full alpha is accummulated.

- **Smoothed and raw pixel view**

  - Nearest or linear filtering - approximation or pixelation.

<br />

## Instructions

Simply use the provided [`default_material.tres`](/addons/texture3d_visualizer/resources/default_material.tres).

<details>
<summary><h3>Manual use</h3></summary>

1. Create a `MeshInstance3D` node in your scene.

2. Set the Mesh to be a `BoxMesh` of size `1x1x1m` - shader treats the mesh as a unit cube - set `scale` if needed.

3. Set the Material to a new `ShaderMaterial` (either on the mesh itself or as Material Override, no difference).

4. Set [`visualizer.gdshader`](/addons/texture3d_visualizer/visualizer.gdshader) as the material's shader.

5. Set your 3D texture as the "Tex" shader parameter.

</details>
<details>
<summary><h3>As a plugin (optional)</h3></summary>
<br />

A basic helper node that sets up the shader is included as a Godot plugin.

1. Enable the "Texture3D Visualizer" plugin via Project Settings.

2. Add a `Texture3DVisualizer` node to your scene.

3. Set your texture as the `tex` shader parameter in Material Override.

The node serves as a starting point.

</details>

<br />

## Known issues

None really. However, room for improvement:

- Allow camera inside the cube.
  - Render onto backfaces, inside the cube, instead of its outer surfaces.

- Shadows and light. Currently unshaded.

- Noise texture mipmaps.
  - Not included here because the noise texture is used only for demo purposes. This addon is about rendering 3D textures, not noise generation.

- Derivatives for mipmaps, maybe.
  - You'd have to start with a mipmaped texture and benchmark to judge if it's actually worth the effort and complexity.

## Common solutions

<details>
<summary>
<b>Q:</b> I'm seeing <strong>curvature</strong> in my texture around the edges.
</summary>
<br />

**A:** Ensure that the box mesh is of size `1x1x1m`. Use `scale` to resize if needed.

<br />
</details>

<details>
<summary>
<b>Q:</b> The texture is <strong>blurred/smoothed</strong>. I want to see the actual pixels with clear edges.
</summary>
<br />

**A:** Swap `filter_linear_mipmap` for `filter_nearest_mipmap` in [`visualizer.gdshader`](/addons/texture3d_visualizer/visualizer.gdshader#L7) to remove any texel approximation/smoothing.

</details>

<br />

## Compatibility

Tested with:

- Vulkan API
- Compatibility/WebGL mode
- Godot v4.8

The wireframe works in Mobile/Forward+ only.

<br />

## Screenshots

<details>
<summary>View</summary>

![Screenshot of Texture3D Visualizer rendering Cellular 3-dimensional noise](/assets/images/screenshot_01.png)

![Screenshot of Texture3D Visualizer rendering Simplex 3-dimensional noise](/assets/images/screenshot_02.png)

![Screenshot of Texture3D Visualizer rendering Perlin 3-dimensional noise](/assets/images/screenshot_03.png)

</details>
