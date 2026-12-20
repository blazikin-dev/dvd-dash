# Building DVD Dash

Use Windows x64 and the [Blazium 0.9.83 editor](https://cdn.blazium.app/release/0.9.83/BlaziumEditor_v0.9.83_windows.64bit.zip). Open `project.godot` and press F5 to run the scene.

## Export a screensaver

1. Download [the screensaver export template](https://github.com/blazikin-dev/dvd-dash/releases/download/toolchain-0.9.0/windows_release_x86_64.screensaver.exe) and save it in the project's `template` directory. Keep its filename unchanged.
2. In Blazium, open **Project → Export** and select **DVD Dash**.
3. Export a release build to `output/DVD Dash.scr`. The preset embeds the game data and uses the native Windows Screensaver platform.

The template is an x64 Blazium 0.9.0.dev build with the screensaver module and OpenGL enabled. The editor and template have different version numbers. This is the combination used for the release. A regular Windows desktop template lacks the required screensaver support.

## Template provenance

The template was compiled from a local Blazium 0.9.0.dev source snapshot with Visual Studio, the Windows SDK, Python and SCons. From a matching engine source tree with the screensaver module, the build command is

```powershell
py -m SCons platform=windows target=template_release arch=x86_64 screensaver_template=yes disable_3d=yes vulkan=no d3d12=no optimize=none debug_symbols=no modules_enabled_by_default=no module_gdscript_enabled=yes module_screensaver_enabled=yes module_text_server_fb_enabled=yes module_freetype_enabled=yes module_svg_enabled=yes module_regex_enabled=yes module_jpg_enabled=yes module_webp_enabled=yes module_godot_physics_2d_enabled=yes -j16
```

Copy `bin/blazium.windows.template_release.x86_64.screensaver.exe` to `template/windows_release_x86_64.screensaver.exe`. Use the downloadable template for the exact binary used by the automated build.

## Downloads

| File | SHA-256 |
| --- | --- |
| Editor ZIP | `CC044A02FF699CD8D174C26234BF76982FE353374790F74C402F049FB422CEA9` |
| Screensaver template | `C30099A0CF6BDBABEB86B8E1D9B8A201DCC5B2C0DC492E6A09B08799E5CF0ACE` |

## Automated releases

[GitHub Actions](https://github.com/blazikin-dev/dvd-dash/actions/workflows/release.yml) builds a Windows x64 ZIP for pull requests. Every merge or push to the default branch builds a new version and publishes the ZIP, its SHA-256 checksum and the one-minute demo. A manual run on the default branch can also publish a release. Other branches cannot publish.

The build runs on Windows with read-only repository access. A separate publishing job receives only the packaged files. It verifies the ZIP checksum, tags the exact commit as `v1.0.<run number>` and publishes the release. Only a build of the current default branch tip can become the latest download.

To run the same build locally, use PowerShell 7 in a fresh checkout and run `./.github/build.ps1`. It downloads the pinned editor and template, verifies both digests, and writes the files to `output/release/`.
