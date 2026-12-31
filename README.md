<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="logo-assets/svg/banners/readme-header-dark.svg">
    <img alt="finalUNC, the final UNC test" src="logo-assets/svg/banners/readme-header-light.svg" width="640">
  </picture>
</h1>

The final UNC test for Roblox script executors. It calls every function that your executor adds, compares the result with the correct one, and tells you what is wrong and how to fix it.

**322 functions and protections, 2456 checks**, open source and readable.

**[Play the test lobby](https://www.roblox.com/games/91616850510630)** | [Guide](Documentation/Guide.md) | [All functions](Documentation/README.md) | [Settings](Documentation/Settings.md) | [Contribute](CONTRIBUTING.md) | [Discord](https://discord.gg/nvvkcE4dfQ)

![The finalUNC window with a failed check of base64encode](assets/window.png)

## Run it

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/sevenv1/finalUNC/main/finalUNC.luau"))()
```

It works in every game. For the most exact result, run it in the [finalUNC lobby on Roblox](https://www.roblox.com/games/91616850510630).

No web access? Put [`finalUNC.luau`](finalUNC.luau) in the workspace folder and run `loadstring(readfile("finalUNC.luau"))()`.

## Find and fix what fails

- **Copy** on a failed check gives you the problem, the expected and the real value, the stack, the fix, and a link to the code of the check.
- **Copy for AI** puts all failures in one prompt. Paste it into the AI that has your source code and let it fix them.
- **Share** gives you a link to a web page with your result. The whole result is in the link, so nothing is uploaded. In the lobby you can also get a **verified link**: the lobby server checks the result and saves it, so it is hard to fake.
- **Run tests** runs only the failed functions, the standard, all functions, or every single test. You choose strict or lenient there too.

Test one function while you work on it:

```lua
shared.finalUNC = {Only = {"hookfunction"}}
```

Test only what every executor should have, and only if it works at all:

```lua
shared.finalUNC = {Standard = true, Lenient = true}
```

Run every single test, also the ones that can crash a weak executor or need your eyes:

```lua
shared.finalUNC = {All = true}
```

Set these before the `loadstring` line. There are [more settings](Documentation/Settings.md), and the [guide](Documentation/Guide.md) shows how to read a result, find a crash and use the results in a script.

## Read the result

| State | Meaning |
| --- | --- |
| **Working** | Every check that ran passed. |
| **Partial** | An edge case failed, and no core check did. |
| **Broken** | A core check failed. Scripts can't rely on this function. |
| **Missing** | The executor doesn't have this function. |
| **Skipped** | Nothing to test. The reason is next to it, and it doesn't change the score. |

**Standard** functions are the score: everything that sUNC, UNC, ThoroughTest and Myriad test, and what nearly every executor has. The rest are **extras**. They are tested when they are there, and no executor loses a point without them. Security has its own score.

**Strict** counts every edge case. **Lenient** only asks if a function works. A strict run shows you both numbers. [How the score works](Documentation/Guide.md#how-the-score-works)

## Is it safe to run?

Yes. It writes only in the workspace folder, deletes only its own test files, and puts back every hook and setting that it changes. The report never has your hardware id, clipboard, cookies, tokens or IP address. [Everything it does on your PC](Documentation/Guide.md#what-it-does-on-your-pc)

## The lobby

[![The finalUNC lobby](assets/lobby.png)](https://www.roblox.com/games/91616850510630)

**[Join the lobby on Roblox](https://www.roblox.com/games/91616850510630)** (the game is called "snow cold simulator")

A cabin in a snowy forest, with a known script, Actor, signal and remote for each check. This gives the most exact result, because nothing is skipped for a missing object. The source is in [`place`](place/README.md).

## The code

| Folder | Content |
| --- | --- |
| [`src/Functions`](src/Functions) | One file for each function, sorted by category |
| [`src/Support`](src/Support) | Helpers that several checks share |
| [`src/Runner`](src/Runner) | Runs the checks and gives each function its result |
| [`src/Test`](src/Test) | The `Test` object that each check gets |
| [`src/Report`](src/Report) | The score, the text report, the AI prompt and the result link |
| [`src/Window`](src/Window) | The window |
| [`Documentation`](Documentation/README.md) | One page for each function, and the guides |
| [`place`](place/README.md) | The lobby |
| [`site`](site) | The page that shows a shared result |

Build it with `rokit install` and `python tools/build.py`. [CONTRIBUTING.md](CONTRIBUTING.md) shows how to add your first check in about five minutes.

Did finalUNC give a wrong result? Press **Copy** on the check and [open an issue](https://github.com/sevenv1/finalUNC/issues), or tell us on [Discord](https://discord.gg/nvvkcE4dfQ).

## Credits

Thank you to all the people in [credits.md](credits.md).
