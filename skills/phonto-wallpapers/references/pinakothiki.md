# Publishing on Pinakothiki

Pinakothiki (https://pinakothiki.museslabs.org, repository `museslabs/pinakothiki`) is the gallery of phonto wallpapers. A wallpaper joins it with a pull request; once merged, anyone runs it with `phonto pinakothiki:<id>`. The rules here come from the gallery's validator, `src/lib/wallpapers.ts` and `src/lib/images.ts`, which `pnpm build` runs. Newest version online: https://museslabs.org/docs/phonto/publishing/ and https://pinakothiki.museslabs.org/submit/

## Contents

- [The folder](#the-folder)
- [wallpaper.toml](#wallpapertoml)
- [Title, summary, description, tags](#title-summary-description-tags)
- [Licenses](#licenses)
- [The preview image](#the-preview-image)
- [The live preview: [preview]](#the-live-preview-preview)
- [Validate](#validate)
- [Build errors and their fixes](#build-errors-and-their-fixes)
- [Check it as a user would](#check-it-as-a-user-would)
- [The pull request](#the-pull-request)

## The folder

```text
wallpapers/<id>/
  wallpaper.toml        the gallery's: what it is, who made it, its license
  preview.png           the gallery's: one screenshot (.png, .jpg, .jpeg or .webp)
  manifest.toml         the wallpaper: a pack ...
  common.glsl
  image.glsl
  inputs.toml           only if it reads inputs
  ...                   or exactly one .glsl file and no manifest.toml
```

- The folder name is the id: `^[a-z0-9][a-z0-9-]{0,63}$`. Lowercase letters, digits and dashes, starting with a letter or digit, at most 64 characters. Short and descriptive: `rain-on-glass`, `koi`, `zero-tv`. Check that the id is not taken in `wallpapers/`.
- A pack has `manifest.toml` at the top. A single-file wallpaper has exactly one `.glsl` file at the top and no manifest.
- Everything it needs is inside the folder. No absolute paths, no `~/`, no `..`: they would not exist on anyone else's computer. No live images from `~/.cache`.
- Allowed file types: `glsl toml png jpg jpeg webp svg mp4 webm mov txt md json sh mjs js py`. Scripts only to build its images or for its input commands; phonto never runs them. For videos use `.mp4` (H.264) or `.mov`: macOS phonto cannot play `.webm`. phonto cannot load `.svg` as a texture.
- File and folder names: letters, digits, `.`, `-`, `_`, not starting with a dot. No hidden files (`.DS_Store`), no symlinks.
- At most 256 files and 25 MB, not counting wallpaper.toml and the preview. Users download all of it.

## wallpaper.toml

```toml
title = "Rain on glass"
author = "your-github-username"
summary = "Drops run down the window, faster when your computer is busy."
description = """
Longer, if it needs it. Leave a blank line between paragraphs.
"""
tags = ["rain", "weather"]
license = "MIT"
added = 2026-11-24
source = "https://www.shadertoy.com/view/..."

[preview]
hint = "click the glass"
```

| key | rule |
| --- | --- |
| `title` | Required string, at most 60 characters. |
| `author` | Required. The GitHub username of whoever made and submits it: 1-39 characters, letters, digits and single dashes, not starting or ending with a dash. Ask the user for it; never guess. |
| `summary` | Required string, at most 160 characters. One sentence. Shows on the card. |
| `description` | Optional, at most 2000 characters. Paragraphs separated by a blank line (`"""` multi-line string). |
| `tags` | One to six. Each `^[a-z0-9][a-z0-9-]{0,23}$`: lowercase, digits, dashes, at most 24 characters. |
| `license` | Required. One SPDX id from the list in [Licenses](#licenses). |
| `added` | Required. A TOML date, unquoted: `added = 2026-11-24`. The day it joins the gallery: use the date you submit. |
| `source` | Optional. An `https://` URL with no spaces: the work it is based on. Required in spirit for a port. |
| `[preview]` | Optional. See [The live preview](#the-live-preview-preview). |

## Title, summary, description, tags

Write them like the gallery's own. Concrete: what you see, and what it reacts to. No hype words ("stunning", "beautiful", "immersive"), no "This wallpaper...".

| title | summary |
| --- | --- |
| A koi pond | Koi swim over to the food you drop, in the light of the real sun, from dawn to the fireflies at night. |
| Agon | A fisherman and an island cat fight on a floating stage. Play them from the keyboard, or watch the computer play itself. |
| The dashboard of your laptop | A car's instrument cluster for your laptop: the load, the memory, the heat and the battery, with the laptop itself in the middle. |
| Omonia, a workspace at a time | A street of Athens, painted after Tsarouchis, pans to a new shop front every time you switch workspaces. |
| Zero TV | A shelf of VHS tapes under a TV, as a launcher: click a tape and it goes into the VCR and opens a program. |
| The Muses Labs lyre | Three strings play along with whatever your computer plays, and write its chords on a staff. |
| A whiteboard | Sketch boxes, arrows and diagrams in a hand-drawn style, right on your desktop. |

- **Title**: a name for the scene, often "A ..." or "The ...". Sentence case.
- **Summary**: one sentence (rarely two short ones), present tense, the subject doing something, then what drives it ("faster when your computer is busy", "every time you switch workspaces", "in the light of the real sun").
- **Description**: what to try and how (click, keys, drag), what each input does and that it comes from inputs.toml, what happens without it, the `[location]` tip if it follows the sun, the credit for a port. Two or three short paragraphs.
- **Tags**: the subject (`water`, `city`), the style (`retro`, `art`), and what it reacts to (`sun`, `keyboard`, `audio`, `workspaces`, `system` for load and memory). The gallery also derives "reacts to" filters from the code itself.

## Licenses

The gallery accepts exactly these SPDX ids:

`0BSD`, `Apache-2.0`, `BSD-2-Clause`, `BSD-3-Clause`, `CC0-1.0`, `CC-BY-4.0`, `CC-BY-SA-4.0`, `CC-BY-NC-4.0`, `CC-BY-NC-SA-3.0`, `CC-BY-NC-SA-4.0`, `GPL-2.0-only`, `GPL-2.0-or-later`, `GPL-3.0-only`, `GPL-3.0-or-later`, `ISC`, `LGPL-2.1-or-later`, `LGPL-3.0-or-later`, `AGPL-3.0-or-later`, `MIT`, `MPL-2.0`, `Unlicense`, `Zlib`.

- **Original work**: the user chooses. Ask them. MIT is the usual permissive choice; the museslabs wallpapers use `GPL-3.0-or-later`.
- **A copy or change of a gallery wallpaper**: keep its license (all current gallery wallpapers are `GPL-3.0-or-later`). Copying a large part of one makes the new wallpaper a derivative too.
- **A Shadertoy port**: `CC-BY-NC-SA-3.0` unless the author states another license. Ask the author first, credit them in `description`, link the shader in `source`. See [shadertoy.md](shadertoy.md#before-you-port-the-license).
- **Code from elsewhere** (a blog, a library, another shader): its license applies; check it is compatible and credit it in a comment.
- **Images and videos**: the user must have the right to share them under the wallpaper's license. No screenshots of films, no stock art without a licence, no Shadertoy textures.
- The `sun()` helper in `assets/sun.glsl` comes from the `GPL-3.0-or-later` museslabs wallpaper, whose comment says to copy it into your packs. If the wallpaper uses a different license, mention it to the user.

## The preview image

One screenshot, made with phonto:

```sh
XDG_CONFIG_HOME="$(mktemp -d)" phonto dump wallpapers/<id> --at 8 --size 1600x900 -o wallpapers/<id>/preview.png
```

- Exactly one of `preview.png`, `preview.jpg`, `preview.jpeg`, `preview.webp`. Two fail the build.
- 16:9 (width / height within 0.02 of 1.778) and at least 1280 wide: 1600x900, 1920x1080 or 2560x1440.
- At most 4 MB. A detailed 1600x900 PNG can be 2-3 MB. If it is bigger, or to keep the repository small, convert: `magick preview.png -quality 88 preview.webp && rm preview.png`.
- Choose the moment: render several with `scripts/render.sh` and pick the best. It must look like the wallpaper as users see it: the default inputs, or a typical value given with `--input`, a time of day with a preview switch. Not a debug view.
- `phonto dump` alone cannot set inputs or switches. To make the preview with them, render it with the script and convert its frame:

  ```sh
  frames="$(mktemp -d)"
  scripts/render.sh wallpapers/<id> --at 8 --size 1600x900 --input load="1.6 1.4 1.2" -o "$frames"
  magick "$frames/<id>-8s.png" -quality 88 wallpapers/<id>/preview.webp   # or cp it to preview.png
  ```
- It is also the image of the card and of link previews, so it must read at 480 pixels wide.

## The live preview: [preview]

Each wallpaper page runs the shaders in WebGL 2 (`src/lib/phonto-gl.ts`), unchanged, with controls that stand in for the desktop. The gallery picks the controls from what the code reads: `hour` if it uses `iLocation`, `battery` if it uses `iBattery`, `load`, `temperature`, `memory`, `workspace` for those input names, and `audio` with `audio = true`. Separately, each float input other than `load`, `cores`, `temperature`, `memory` and `workspace` gets a 0-100 slider. Override in wallpaper.toml:

```toml
[preview]
controls = ["hour", "battery"]   # any of: hour, battery, load, temperature, memory, audio, workspace
hint = "click the water"         # one line under the preview: what to try
defines = { THEME = "3" }        # replace `#define THEME ...` for the browser only

[preview.inputs.busy]            # the slider of one of its own float inputs
label = "busy"
min = 0
max = 1
step = 0.01
value = 0.2

[preview.actions.browser]        # what an action would run, shown on click
label = "Firefox"
command = "firefox"
```

- Without `controls`, the gallery chooses them as above. A wallpaper that follows the time with `iDate` only (not `iLocation`) gets no hour slider unless you list `hour`. `controls` does not remove the sliders of the wallpaper's own inputs; tune them with `[preview.inputs.<name>]`.
- The canvas is small (about 1.1 million pixels × `render_scale`²): check your wallpaper at 960x540 with dump.
- Its `iLocation` is always the default (`w` = 0), its battery is "no battery" unless the battery control shows, its dark mode is the page's theme.
- With reduced motion, the first frame shows until the viewer presses Play: make frame 0 look like the wallpaper, not an empty buffer.
- Give a `hint` whenever the wallpaper reacts to clicks or keys.

## Validate

Do this in a fork of the gallery:

```sh
gh repo fork museslabs/pinakothiki --clone     # or fork on github.com and git clone
cd pinakothiki
git switch -c wallpaper/<id>
cp -R /path/to/<id> wallpapers/<id>
pnpm install
pnpm build
```

`pnpm build` (Node 22.12 or newer, pnpm from `packageManager`) checks every wallpaper and stops with the full list of problems. The check on the pull request runs the same build. Without network for `pnpm install`, say so and validate the rules by hand with the table below.

Run `pnpm install` and `pnpm build` in a real clone with its own `node_modules`. Do not share `node_modules` between two folders with a symlink: pnpm checks and re-links the dependencies before each `pnpm build`, and it re-links them for the folder you run it in, which breaks the other folder.

The build does **not** compile the shaders and does not check the manifest as strictly as phonto (an unknown manifest key passes the build but phonto refuses it). So also render the copy in the fork with phonto:

```sh
scripts/render.sh wallpapers/<id> --at "1 8 30"
```

`pnpm dev` runs the gallery with live pages, at port 4321 by default; use `pnpm dev --port 4329` if 4321 is busy. You cannot look at the browser page, but the user can, and should, before the pull request.

## Build errors and their fixes

The build fails with `The gallery has N problems:` and one line per problem, prefixed with `wallpapers/<id>:`.

| message | fix |
| --- | --- |
| the folder name is the id: lowercase letters, digits and dashes, up to 64 | Rename the folder. |
| wallpaper.toml is missing | Add it. |
| wallpaper.toml: ... | TOML syntax error, e.g. an unquoted string or a quoted date. |
| wallpaper.toml needs `key`, as a string | Add the key, as a non-empty string. |
| `key` is longer than N characters | title 60, summary 160, description 2000, author 39, license 40. |
| author is the GitHub username of whoever made it | Not a valid GitHub username: no spaces, no `@`. |
| license X isn't one the gallery takes (see CONTRIBUTING.md) | Use an id from the list, spelled exactly (`MIT`, not `mit`). |
| tags needs one to six tags | `tags` must be a list of 1-6 strings. |
| tag "X": lowercase words, digits and dashes | Lowercase, no spaces, at most 24 characters. |
| added is the date it joined the gallery, as a TOML date: added = 2026-11-24 | Unquoted date, no time. |
| source is an https URL | `https://`, no spaces. |
| it has 2 preview images, ... : keep one | Delete the extra. |
| a preview image is missing: preview.webp, preview.png, preview.jpg, preview.jpeg | Add one, with that exact name. |
| preview.png is over 4 MB | Convert to WebP or JPEG. |
| the preview is WxH; it must be 16:9 and at least 1280x720 | Render again at 1600x900. The page build checks this later, so it shows only once the problems above are fixed. |
| X: file names use letters, digits, dots, dashes and underscores, and don't start with a dot | Rename, delete hidden files. |
| X: only plain files and folders | Replace symlinks with the files. |
| X: a .ext file isn't one a wallpaper ships | Remove it or convert it. |
| it has N files, and the most is 256 / its files come to X MB, and the most is 25 MB | Remove, compress, shrink videos. |
| it needs a manifest.toml, or exactly one .glsl file | Add a manifest, or keep one `.glsl` at the top. |
| X.glsl has no mainImage, so phonto can't run it | The single file needs `void mainImage(...)`. |
| manifest.toml: ... | TOML syntax error in the manifest. |
| manifest.toml needs [image] with a shader | Add `[image]` and `shader`. |
| the shader X doesn't exist / the texture X doesn't exist | Fix the path; check case. |
| the texture X is outside the wallpaper's folder | No `~/` or `/` paths. |
| X: a file inside the wallpaper's folder | No `..` and no odd characters in a path. |
| manifest.toml: no [[buffer]] is named X | Fix the channel name. |
| manifest.toml: a channel needs one of buffer, texture, video or keyboard | Fix the channel table. |
| manifest.toml: [actions] names no buffer | `[actions] buffer` must name a `[[buffer]]`. |
| preview.controls: "X" isn't one of hour, battery, load, temperature, memory, audio, workspace | Fix `[preview] controls`. |

## Check it as a user would

Optional, and worth it for a wallpaper with inputs or actions: serve the built gallery and use it with phonto, in temporary folders so nothing of the user's changes.

```sh
pnpm build && pnpm preview --port 4329            # serves dist/; Astro keeps it running in the background
scratch="$(mktemp -d)"
export PHONTO_GALLERY=http://localhost:4329 XDG_CONFIG_HOME="$scratch/config" XDG_DATA_HOME="$scratch/data" TMPDIR="$scratch/tmp"
mkdir -p "$TMPDIR"
phonto gallery show <id>                           # its inputs and actions
phonto settings <id>                               # the suggested commands must appear
phonto settings <id> set-input <name> --suggested --pick 1
phonto dump pinakothiki:<id> --at 5 -o "$scratch/frame.png"   # with that command on
pnpm exec astro preview stop                       # in the fork: stops the server
```

Each line works from a new shell too: set the variables again in each command. If `pnpm preview` stays in the foreground in your Astro version, start it in the background and stop the process that listens on port 4329 (`lsof -ti tcp:4329`).

If `phonto settings` shows no suggestion for an input that inputs.toml has, the entry is broken: a missing `every`, an extra key, or a name not in `[inputs]`.

## The pull request

- One wallpaper per pull request, from a branch of the user's fork. Commit message like the repository's: `feat(wallpapers): add <id>`.
- Only open it when the user says so: it publishes under their name. `gh pr create --repo museslabs/pinakothiki` with the template below, filled in honestly. Leave a box unticked if it is not true, and say why.
- To change a wallpaper later, open another pull request. Its version changes with its files.

The template (`.github/pull_request_template.md`):

```markdown
**Wallpaper:** <id>

- [ ] It's one folder under `wallpapers/`, and it runs with `phonto ./wallpapers/<id>`
- [ ] `wallpaper.toml` has its title, author, summary, tags, license and the date
- [ ] The preview is a 16:9 screenshot of it, at least 1280×720
- [ ] I made it, or its license lets me share it, and `source` links to the original
- [ ] `pnpm build` passes

**What it reacts to, and anything we should know** (input commands, actions, things to try):
```

You can only verify "it runs" with dump. Ask the user to play it on their own desktop (`phonto ./wallpapers/<id>`) and tick that box themselves. In the last part, list each input and its suggested commands and on which systems you tested them, each action, the keys, and what to click. Reviewers check that it runs, that it is shareable under its license, and that its commands do what their comments say.
