<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="logo-assets/svg/banners/readme-header-dark.svg">
    <img alt="finalUNC, the final UNC test" src="logo-assets/svg/banners/readme-header-light.svg" width="640">
  </picture>
</h1>

A test for Roblox script executors. It calls every function your executor adds, checks what comes back, and tells you what is wrong and how to fix it. **322 functions and protections, 2467 checks**, and you can read all of the code.

[Website](https://finalunc.cloud) | [Docs](https://docs.finalunc.cloud) | [Play the lobby](https://www.roblox.com/games/91616850510630) | [Discord](https://discord.gg/nvvkcE4dfQ)

![The finalUNC window with a failed check of base64encode](assets/window.png)

## Run it

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/sevenv1/finalUNC/main/finalUNC.luau"))()
```

It works in every game and usually takes less than a minute. If you want the most exact result, run it in the [lobby](https://www.roblox.com/games/91616850510630), because other games don't have everything that the checks need.

If your executor can't load scripts from the web yet, put [`finalUNC.luau`](finalUNC.luau) in its workspace folder and run `loadstring(readfile("finalUNC.luau"))()`.

## When something fails

Click the function. You see what the check expected, what your executor did, and how to fix it. Press **Copy** to take all of that with you, or **Copy for AI** to get every failure as one prompt for the AI that has your source code.

While you work on one function, you can run only that one. Put this above the `loadstring` line:

```lua
shared.finalUNC = {Only = {"hookfunction"}}
```

A few more that are good to know:

```lua
shared.finalUNC = {Standard = true} -- only what every executor should have
shared.finalUNC = {Lenient = true}  -- does it work at all? No edge cases
shared.finalUNC = {All = true}      -- everything, even checks that can crash a weak executor
```

The rest is in the [settings](https://docs.finalunc.cloud/settings).

## The score

Only the standard functions count: the ones that sUNC, UNC, ThoroughTest and Myriad test, plus what nearly every executor has. Rare functions are tested too when your executor has them, but nobody loses points without them. Security has its own score. [More about the score](https://docs.finalunc.cloud/guide#how-the-score-works)

## Share your result

**Share** > **Result link** gives you a link to a page with your whole result. Nothing gets uploaded for that, the result is packed into the link.

In the lobby you can also get a **verified link**, like `finalunc.cloud/7f3kQ2a`. There the game server watches 59 of the functions work, then checks and saves your result, so it is a lot harder to fake. [Here is what it saves](SERVER.md).

## Is it safe?

Yes. It only writes in the workspace folder, only deletes its own test files, and puts back everything it changes. Your hardware id, clipboard, cookies, tokens and IP address are never in a report. [The full list](https://docs.finalunc.cloud/guide#what-it-does-on-your-pc)

## The lobby

[![The finalUNC lobby](assets/lobby.png)](https://www.roblox.com/games/91616850510630)

A warm cabin in the snow, with a TV, a radio and way too much cocoa. It also has a known script, signal and remote for each check, so nothing gets skipped. On Roblox it is called "snow cold simulator", and its source is in [`place`](place/README.md).

## Help out

Got a wrong result? Press **Copy** on the check and [open an issue](https://github.com/sevenv1/finalUNC/issues), or tell us on [Discord](https://discord.gg/nvvkcE4dfQ).

Want to add a check? Each function is one file in [`src/Functions`](src/Functions) and one page in [`Documentation`](Documentation/README.md). `rokit install` gets the tools and `python tools/build.py` builds it. [CONTRIBUTING.md](CONTRIBUTING.md) walks you through your first one.

Thank you to everybody in [credits.md](credits.md).
