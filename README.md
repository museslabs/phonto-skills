# phonto skills

This repository holds an agent skill for [phonto](https://github.com/museslabs/phonto). A skill is a set of instructions and files that a coding agent loads when a task needs it. With this skill, a coding agent such as Claude Code, Codex or Cursor can help you make an interactive wallpaper for phonto. It can also get the wallpaper ready for [Pinakothiki](https://pinakothiki.museslabs.org), the gallery of phonto wallpapers.

An interactive wallpaper is a shader that phonto draws on your desktop. A shader is a small program that the graphics card runs for each pixel. It can react to the time and the sun, dark mode, the pointer and the keyboard. It can also react to the battery, sound, and the numbers that your own commands print.

## Install

```sh
npx skills add museslabs/phonto-skills
```

This command uses the open [`skills`](https://github.com/vercel-labs/skills) command-line tool, which needs Node.js 22.20 or later. The tool asks which agents get the skill. It installs the skill for the current project. To install it for all your projects, add `-g`:

```sh
npx skills add museslabs/phonto-skills -g
```

In Claude Code, you can also install the skill as a plugin:

```text
/plugin marketplace add museslabs/phonto-skills
/plugin install phonto-wallpapers@museslabs
```

## What you need

- phonto 0.6.0 or later. The `phonto --help` command must list the `gallery` and `settings` commands. See [Installing](https://museslabs.org/docs/phonto/installing/).
- On Linux, a Wayland session. The agent renders frames in your session.
- For a wallpaper that goes to Pinakothiki: a GitHub account, Node.js, and pnpm.

## What it helps with

After you install the skill, ask your agent for a wallpaper in your own words. For example: "Make me a phonto wallpaper of rain on a window that gets heavier when my computer is busy." The skill gives the agent the steps and the facts for each part of the work:

- Choose between one `.glsl` file and a pack. A pack is a folder with a `manifest.toml`, its shaders, and its images.
- Write the shader, and port a shader from [Shadertoy](https://www.shadertoy.com) with its license.
- Render frames to image files and look at them. The agent uses `phonto dump` and never changes your desktop wallpaper.
- Read the time, the sun, dark mode, the pointer, clicks, the keyboard, the battery, sound, and several displays.
- Read numbers from commands, and run commands when you click the wallpaper. The agent suggests commands. It does not turn them on for you.
- Keep the wallpaper cheap, because it runs all day and often on battery.
- Write `wallpaper.toml`, make the preview image, and make sure that the gallery accepts the wallpaper.
- Prepare the pull request to Pinakothiki. A pull request is a request on GitHub to add your change to a repository. The agent opens it only when you ask.

The skill also works without a network connection. Its files hold every rule that it needs.

## What is in this repository

| path | what it is |
| --- | --- |
| `skills/phonto-wallpapers/SKILL.md` | The steps and the checklists that the agent follows. |
| `skills/phonto-wallpapers/references/` | The details, which the agent reads when it needs them. |
| `skills/phonto-wallpapers/assets/` | Starting points: one shader file, a pack with one buffer, a `wallpaper.toml`, an `inputs.toml`, and a function for the sun. |
| `skills/phonto-wallpapers/scripts/render.sh` | A script that renders frames of a wallpaper with `phonto dump`. |
| `.claude-plugin/marketplace.json` | The file that lets Claude Code install the skill as a plugin. |

## Links

- [Making a wallpaper](https://museslabs.org/docs/phonto/making-wallpapers/), the phonto documentation for wallpaper authors.
- [Interactive wallpapers](https://museslabs.org/docs/phonto/interactive-wallpapers/), the phonto documentation for people who play them.
- [Publishing on Pinakothiki](https://museslabs.org/docs/phonto/publishing/), and the [submission guide](https://pinakothiki.museslabs.org/submit/) of the gallery.
- [Pinakothiki](https://pinakothiki.museslabs.org), the gallery, and its repository [museslabs/pinakothiki](https://github.com/museslabs/pinakothiki).

## License

The skill is under the MIT license. See [LICENSE](LICENSE). This includes the templates and `sun.glsl`, so a wallpaper that starts from them can have any license.
