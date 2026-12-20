<p align="center">
  <img src=".github/media/dvd-dash.png" alt="DVD Dash by Blazikin. A tiny blue-haired runner kicks the DVD logo toward the corner." width="100%">
</p>

# DVD Dash

**Everyone wants the DVD logo to hit the corner. She’s willing to do something about it.**

DVD Dash is a Windows screensaver built with [Blazium](https://github.com/blazium-games/blazium). A tiny runner races around the logo to avoid getting squashed. She dances when it hits a corner and gets a little angrier every time it *almost* does. On the third miss, she takes a running kick.

**[Download for Windows x64](https://github.com/blazikin-dev/dvd-dash/releases/latest/download/DVD-Dash-Windows-x64.zip)** · [Watch the full minute](https://raw.githubusercontent.com/blazikin-dev/dvd-dash/main/.github/media/DVD-Dash-60s.mp4) · [Jump to the kick](https://raw.githubusercontent.com/blazikin-dev/dvd-dash/main/.github/media/finale.mp4)

[![The third near miss, the kick, the scramble back to the logo and the victory dance](.github/media/last-straw.gif)](https://raw.githubusercontent.com/blazikin-dev/dvd-dash/main/.github/media/finale.mp4)

## Try it on Windows

1. Download the **Windows x64 ZIP** above and extract it to a folder you’ll keep.
2. Double-click **DVD Dash.scr** to preview it. Move the mouse or press a key to exit.
3. To use it when your computer is idle, right-click **DVD Dash.scr** and choose **Install**. On Windows 11 you may need **Show more options** first. Pick a wait time in Screen Saver Settings and click **Apply**.

The screensaver is a standalone Windows program. You don’t need Blazium installed to run it. The build is unsigned. Each [release](https://github.com/blazikin-dev/dvd-dash/releases/latest) includes a SHA-256 checksum for the ZIP.

## Challenge accepted

[@YUKI_DOT_EXE](https://x.com/YUKI_DOT_EXE) started this on X. [The first post](https://x.com/YUKI_DOT_EXE/status/2134336629703651755) made me want to build it. [The next one](https://x.com/YUKI_DOT_EXE/status/2134396094507536693) made me realize they thought I was kidding. Then came [the challenge](https://x.com/YUKI_DOT_EXE/status/2134407492075426300).

**Challenge accepted. LET’S GO!** — [Blazikin](https://x.com/blazikin_dev)

## Watch her lose patience

| In the [60-second recording](https://raw.githubusercontent.com/blazikin-dev/dvd-dash/main/.github/media/DVD-Dash-60s.mp4) | What to look for |
| --- | --- |
| 0:08 | The first miss earns a stomp. |
| 0:13 | A perfect hit earns a dance. She still remembers the miss. |
| 0:19 | Another near miss. Now there’s steam. |
| 0:51 | Third strike. She runs around to the other side. |
| 0:54 | She kicks the logo into the bottom-left corner and knocks herself backward. |
| 0:56 | She catches up, jumps aboard and finally celebrates. |

<p align="center"><img src=".github/media/celebration.gif" width="480" alt="The runner hops and spins with a pixel heart and confetti on a corner hit."></p>

## How she stays alive

[The planner](planner.gd) uses goal-oriented action planning (GOAP). Picture 16 stepping stones around the edge of the logo. At each step she looks 1.2 seconds ahead and compares routes that walk, sprint or turn around. A route is only safe if she fits between the moving logo and the screen edge all the way through it.

A near miss counts when the logo hits a side within 32 logical pixels of a corner. The third miss changes the trajectory. After the kick, she has to predict where the logo will rebound and jump back on. [The animation code](dash.gd) gives those decisions a face, from the first alarm to the last puff of steam.

## Open the project

Clone this repo, import [project.godot](project.godot) in **Blazium 0.9.83**, and press **F5**. The editor preview runs in a window. See [Building DVD Dash](BUILDING.md) to export a standalone screensaver.

Found a spot where she gets stuck? [Open an issue](https://github.com/blazikin-dev/dvd-dash/issues/new) with your screen resolution, monitor layout and what she was doing.

---

Made by [Blazikin](https://github.com/blazikin-dev) · [Blazium Engine](https://github.com/blazium-games/blazium) · [Original bouncing DVD reference](https://www.youtube.com/watch?v=5mGuCdlCcNM)

Unofficial fan project. The DVD mark belongs to its respective rights holders. Blazium and its dependencies have their own [license](template/Blazium-LICENSE.txt) and [notices](template/Blazium-COPYRIGHT.txt).
