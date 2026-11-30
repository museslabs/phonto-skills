# Publishing on Pinakothiki

Pinakothiki (https://pinakothiki.museslabs.org, repository `museslabs/pinakothiki`) is the gallery of phonto wallpapers. A wallpaper joins it with a pull request; once merged, anyone runs it with `phonto pinakothiki:<id>`. The rules here come from the gallery's validator (`src/lib/wallpapers.ts`, `src/lib/images.ts`), which `pnpm build` runs. Newest version online: https://museslabs.org/docs/phonto/publishing/ and https://pinakothiki.museslabs.org/submit/

## Contents

- [The folder: always a pack](#the-folder-always-a-pack)
- [wallpaper.toml](#wallpapertoml)
- [Title, summary, description, tags](#title-summary-description-tags)
- [Licenses](#licenses)
- [The preview image](#the-preview-image)
- [The live preview: [preview]](#the-live-preview-preview)
- [Validate](#validate)
- [Build errors and their fixes](#build-errors-and-their-fixes)
- [Check it as a user would](#check-it-as-a-user-would)
- [The pull request](#the-pull-request)

## The folder: always a pack

```text
wallpapers/<id>/
  wallpaper.toml        the gallery's: what it is, who made it, its license
  preview.png           the gallery's: one screenshot
  manifest.toml         the wallpaper, always a pack
  image.glsl
  ...                   its other shaders, images, inputs.toml
```

Every submission is a pack, with `manifest.toml` at the top. The build also accepts a folder that holds one `.glsl` and no manifest, but phonto takes that folder for a video: `phonto ./wallpapers/<id>` and `phonto dump ./wallpapers/<id>` both fail with `Error: no video track in asset`. The pull request template asks the submitter to confirm that the folder command runs, and all seven gallery wallpapers are packs.

To turn a single-file wallpaper into a pack:

1. Save the shader as `wallpapers/<id>/image.glsl`, unchanged.
2. Write `wallpapers/<id>/manifest.toml`:

   ```toml
   fps = 30

   [image]
   shader = "image.glsl"
   ```

3. Keep `fps = 30` when everything on screen moves slowly: drifting, rising, panning, light that changes over minutes. Delete the line (phonto's default is 60) when it follows the pointer, plays a game or reacts to sound. A wallpaper runs all day, so 30 halves its GPU cost, and a single file always runs at 60: the manifest is the only place to set it. In the gallery, koi and dashboard run at 30, agon and sketch at 60.

The rules for what goes in the folder:

- The folder name is the id: `^[a-z0-9][a-z0-9-]{0,63}$`. Short and descriptive: `rain-on-glass`, `koi`, `zero-tv`. Check that `wallpapers/<id>` does not exist yet.
- Everything it needs is inside the folder. No absolute paths, no `~/`, no `..`: they would not exist on anyone else's computer. No live images from `~/.cache`.
- Every file has one of these extensions: `glsl toml png jpg jpeg webp svg mp4 webm mov txt md json sh mjs js py`. A file with none fails, so name a license file `LICENSE.txt` or `LICENSE.md`, not `LICENSE`.
- Videos are `.mp4` (H.264) or `.mov`: macOS phonto cannot play `.webm`. phonto cannot load `.svg` as a texture.
- Scripts are only for building its images, like dashboard's `labels.mjs`. phonto never runs them, and an input command runs with `sh -c` in phonto's working directory, not the wallpaper's, so it cannot call a script shipped in the folder.
- File and folder names: letters, digits, `.`, `-`, `_`, not starting with a dot. No hidden files (`.DS_Store`), no symlinks.
- Every path in the manifest matches the file's case exactly (`font.png`, not `Font.png`). On macOS the build passes either way, but the pull request check runs on Linux, where the wrong case fails, and so does phonto on Linux.
- At most 256 files and 25 MB, not counting wallpaper.toml and the preview. Users download all of it.

## wallpaper.toml

Copy `assets/wallpaper.toml` and replace every value. Its placeholder date fails the build on purpose, so a copied date never ships.

| key | rule |
| --- | --- |
| `title` | Required string, at most 60 characters. |
| `author` | Required. The GitHub username of whoever made and submits it: 1-39 characters, letters, digits and single dashes, not starting or ending with a dash. Ask the user for it; never guess. |
| `summary` | Required string, at most 160 characters. Shows on the card. |
| `description` | Optional, at most 2000 characters, paragraphs separated by a blank line (`"""` string). Put commands and file names in backticks, as the gallery does, and close each one in the same paragraph: an unpaired backtick fails the build. When there is nothing to say, delete the key: `description = ""` fails. |
| `tags` | One to six. Each `^[a-z0-9][a-z0-9-]{0,23}$`. |
| `license` | Required. One SPDX id from the list in [Licenses](#licenses). |
| `added` | Required. Today's date as an unquoted TOML date: `added = 2026-11-28`. `date +%F` prints it. The gallery lists wallpapers newest first by it, so a copied example date files it in the wrong place. A quoted date is a string and fails. |
| `source` | An `https://` URL with no spaces: the work it is based on. Give it for every port or adaptation; the build does not require it, but the license and the reviewers do. |
| `[preview]` | Optional. See [The live preview](#the-live-preview-preview). |

## Title, summary, description, tags

Write them like the gallery's own. Concrete: what you see, and what it reacts to. No hype words ("stunning", "beautiful", "immersive"), no "This wallpaper...". Never reuse the shape of a gallery title for a new one.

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
- **Summary**: one sentence, present tense, the subject doing something, then what drives it ("faster when your computer is busy", "every time you switch workspaces", "in the light of the real sun").
- **Description**: what to try and how (click, keys, drag), what each input does and that its command comes from `inputs.toml`, what happens without it, the `[location]` tip if it follows the sun, the credit for a port. Two or three short paragraphs.
- **Tags**: the subject (`water`, `city`), the style (`retro`, `art`), and what it reacts to (`sun`, `keyboard`, `audio`, `workspaces`, `system` for load and memory).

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

Dump it straight to `preview.png`:

```sh
XDG_CONFIG_HOME="$(mktemp -d)" phonto dump wallpapers/<id> --at 8 --size 1600x900 -o wallpapers/<id>/preview.png
```

- A 1600x900 PNG from dump comes to 0.2-1.9 MB, under the 4 MB limit, so it needs no conversion and no ImageMagick, which stock macOS lacks.
- Never dump to `.jpg`: dump fails on it for interactive wallpapers and leaves an empty file.
- Only if `preview.png` is over 4 MB, convert it to JPEG and delete the PNG, since two previews fail the build: `sips -s format jpeg -s formatOptions 85 preview.png --out preview.jpg` on macOS, `magick preview.png -quality 88 preview.jpg` elsewhere (`convert` on ImageMagick 6). WebP is optional.
- The name is all lowercase. `preview.PNG` fails the build (`no preview image` on macOS).
- 16:9 (width / height within 0.02 of 1.778) and at least 1280 wide: 1600x900, 1920x1080 or 2560x1440.
- Choose the moment: render several and copy the best. `phonto dump` cannot set inputs or switches, so add `--input` or `--define` here when the preview needs them:

  ```sh
  frames="$(mktemp -d)"
  scripts/render.sh wallpapers/<id> --at "3 8 20" --size 1600x900 -o "$frames"   # --input load="1.6 1.4 1.2"
  cp "$frames/<id>-8s.png" wallpapers/<id>/preview.png
  ```

  It must look like the wallpaper as users see it: the default inputs or a typical value, a time of day set with a preview switch. Never a debug view.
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
- With reduced motion, the first frame shows until the viewer presses Play: make frame 0 show the scene, not an empty buffer. Trails that fill in over the first seconds are fine; never replay past frames on `iFrame == 0` to fake them.
- Give a `hint` whenever the wallpaper reacts to clicks or keys.

## Validate

In a fork of the gallery:

```sh
gh repo fork museslabs/pinakothiki --clone     # or fork on github.com and git clone
cd pinakothiki
git switch -c wallpaper/<id>
cp -R /path/to/<id> wallpapers/<id>
corepack pnpm install
corepack pnpm build
```

- Node 22.12 or newer. `corepack pnpm` runs the pnpm version in `packageManager` whether or not `pnpm` is installed; use plain `pnpm` if it is on PATH.
- `pnpm install` and the first `pnpm build` both need the network: the build downloads the site's fonts and caches them in `node_modules/.astro/fonts`. Without network, say so and check the rules by hand against this file.
- Give the fork its own `node_modules`. Never symlink it from another clone: pnpm re-links the dependencies for the folder you build in, which breaks the other one.
- The build checks every wallpaper and stops with the full list of problems ([below](#build-errors-and-their-fixes)). Fix them all and build again. The pull request check runs the same build, on Linux.

The build does not compile the shaders, does not check the manifest as strictly as phonto (an unknown manifest key passes the build, and phonto refuses it), and does not check the entries of `inputs.toml`. So also render the copy in the fork:

```sh
scripts/render.sh wallpapers/<id> --at "1 8 30"
```

and, if it has `inputs.toml`, [check it as a user would](#check-it-as-a-user-would).

`pnpm dev` serves the gallery with live pages at port 4321 (`--port 4329` if that is busy). You cannot look at the page; ask the user to, before the pull request.

## Build errors and their fixes

The build fails with `The gallery has N problem:` (or `problems:`) and one `- wallpapers/<id>: <message>` line per problem. The preview's 16:9 and name checks run later and fail alone, once the others are fixed, as `Caught error rendering /index.json: Error: wallpapers/<id>: <message>`.

| message | fix |
| --- | --- |
| the folder name is the id: lowercase letters, digits and dashes, up to 64 | Rename the folder. |
| only folders belong in wallpapers/ | Move the stray file into the wallpaper's folder, or delete it. |
| wallpaper.toml is missing | Add it. |
| wallpaper.toml: ... | TOML syntax error, e.g. an unquoted string such as `license = MIT`. |
| wallpaper.toml needs X, as a string | Give the key a non-empty string. For `description`, delete the key instead of leaving it empty. |
| X is longer than N characters | title 60, summary 160, description 2000, author 39, license 40. |
| author is the GitHub username of whoever made it | Not a valid GitHub username: no spaces, no `@`. |
| description has a ` without its pair | Close every backtick within the same paragraph. |
| license X isn't one the gallery takes (see CONTRIBUTING.md) | Use an id from the list, spelled exactly (`MIT`, not `mit`). |
| tags needs one to six tags | `tags` must be a list of 1-6 strings. |
| tag "X": lowercase words, digits and dashes | Lowercase, no spaces, at most 24 characters. |
| added is the date it joined the gallery, as a TOML date: added = 2026-11-24 | Today's date, unquoted, no time. Not the date in the message. |
| source is an https URL | `https://`, no spaces. |
| it has 2 preview images, X and Y: keep one | Delete the extra. |
| a preview image is missing: preview.webp, preview.png, preview.jpg, preview.jpeg | Add one, with that exact name. |
| X is over 4 MB | Convert to JPEG ([The preview image](#the-preview-image)). |
| X: file names use letters, digits, dots, dashes and underscores, and don't start with a dot | Rename, delete hidden files. |
| X: only plain files and folders | Replace symlinks with the files. |
| X: a .ext file isn't one a wallpaper ships | Remove it or convert it. `.(none)`: add an extension (`LICENSE.txt`). |
| it has N files, and the most is 256 / its files come to X MB, and the most is 25 MB | Remove, compress, shrink videos. |
| it needs a manifest.toml, or exactly one .glsl file | Add `manifest.toml` ([The folder](#the-folder-always-a-pack)). |
| manifest.toml: ... | TOML syntax error in the manifest. |
| manifest.toml needs [image] with a shader | Add `[image]` and `shader`. |
| the shader X doesn't exist / the texture X doesn't exist | Fix the path, case included. |
| the texture X is outside the wallpaper's folder | No `~/` or `/` paths. |
| X: a file inside the wallpaper's folder | No `..` and no odd characters in a path. |
| manifest.toml: no [[buffer]] is named X | Fix the channel name. |
| manifest.toml: a channel needs one of buffer, texture, video or keyboard | Fix the channel table. |
| manifest.toml: [actions] names no buffer | `[actions] buffer` must name a `[[buffer]]`. |
| inputs.toml: ... | TOML syntax error in inputs.toml. |
| preview.controls: "X" isn't one of hour, battery, load, temperature, memory, audio, workspace | Fix `[preview] controls`. |
| the preview is WxH; it must be 16:9 and at least 1280x720 | Dump it again at 1600x900. |
| no preview image | The name has capitals: rename it to `preview.png`. |

## Check it as a user would

Required when the wallpaper ships `inputs.toml`. The build checks only that the file parses. phonto drops a broken entry without a word (a missing `every`, an `every` of 0 or less, an extra key, a name the manifest's `[inputs]` does not have), and every entry after it moves up one `--pick` number. `phonto settings <id>` is the only check. Serve the built gallery and run it, in temporary folders so nothing of the user's changes:

```sh
corepack pnpm build && corepack pnpm preview --port 4329 --background   # serves dist/
scratch="$(mktemp -d)"
export PHONTO_GALLERY=http://localhost:4329 XDG_CONFIG_HOME="$scratch/config" XDG_DATA_HOME="$scratch/data" TMPDIR="$scratch/tmp"
mkdir -p "$TMPDIR"
phonto gallery show <id>                           # its inputs and actions
phonto settings <id>                               # one suggestion per entry of inputs.toml
phonto settings <id> set-input <name> --suggested --pick 1
phonto dump pinakothiki:<id> --at 5 -o "$scratch/frame.png"   # with that command on
corepack pnpm exec astro preview stop              # stops the server
```

Each line works from a new shell too: set the variables again in each command.

Count the suggestions for each input against the entries in inputs.toml. One missing means a broken entry: fix it and build again. Then check that every `--pick` number you wrote (in inputs.toml's comments, the description, the pull request) matches the numbered list.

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
