<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="logo-assets/svg/banners/readme-header-dark.svg">
    <img alt="finalUNC, the final UNC test" src="logo-assets/svg/banners/readme-header-light.svg" width="640">
  </picture>
</h1>

A test for Roblox script executors. It runs each function that an executor adds, compares the result with the correct one, and shows what is wrong and how to fix it.

**320 functions and protections, 2373 checks**, open source and readable.

[Run it](#run-it) | [Read the result](#read-the-result) | [Settings](#settings) | [Documentation](Documentation/README.md) | [Add a check](CONTRIBUTING.md) | [Discord](https://discord.gg/nvvkcE4dfQ)

![The finalUNC window with a failed check of base64encode](assets/window.png)

## Run it

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/sevenv1/finalUNC/main/finalUNC.luau"))()
```

No web access? Put [`finalUNC.luau`](finalUNC.luau) in the workspace folder of your executor:

```lua
loadstring(readfile("finalUNC.luau"))()
```

It works in every game. The [finalUNC lobby](#the-lobby) gives the most exact result. It has a known script, actor, signal and remote for the checks, so they are not skipped because the game lacks one.

## What you get

- A failed check shows the problem, the expected result, the result that it got, the error and how to fix it.
- A missing function shows what it should do and how to build it.
- Rare functions are optional. finalUNC tests them when they are there, and no executor loses a point without them.
- The checks include hard cases: yields through hooks, upvalue limits, binary data, deferred signals, other threads and garbage collection.
- Security has its own score. It shows if a bad script could read your files, spend your Robux or use your login.
- Each function has a [page](Documentation/README.md) with its syntax, behavior, an example and notes for executor developers.

## Read the result

| Status | Meaning |
| --- | --- |
| **Working** | Every check that ran passed. |
| **Partial** | An edge case failed, and no core check did. |
| **Broken** | A core check failed. Scripts cannot rely on this function. |
| **Missing** | The executor does not have this function. |
| **Skipped** | The function is optional and not there, or the game, the device or a setting does not allow the check. It does not change the score. |

<details>
<summary><b>How the score works</b></summary>

<br>

The score is the average of all Standard and Extended functions. A working function counts fully. A partial function counts by the share of its checks that passed. A broken or missing function counts as zero, because no script can rely on it. A function is not in the score if none of its core checks has a result, even when an edge case fails.

- **Standard**: sUNC or UNC documents the function.
- **Extended**: no standard describes it, but at least half of the executors that we compared have it.
- **Optional**: fewer executors have it. finalUNC tests it when it is there, and the report says how many work. It never changes the score, so a new idea of one executor costs nobody a point.
- **Security**: protections of the user, with a separate score. A protection counts only when there is something to protect. For example, a script without the right to spend Robux needs no block for it. The report says how many protections it could test.

These lines can appear in the report:

- **Proof: 12 functions need the finalUNC lobby for the full proof.** The checks look at a result from the side of the game, and this game has no script that helps. The score does not change.
- **Proof: 28 functions need your help for the full proof.** No script can see a drawing, a console window or a message box. The checks run, and a wrong result is a failure, but a pass counts only after you answered a question with the setting `Prompt`.
- **Score: none, because the runner failed its own test.** finalUNC tests itself before each run. Something changed how `pcall`, `xpcall`, `task.spawn` or another basic function works, so no result would be right. Join the game again and run only finalUNC.

</details>

## Settings

Set `shared.finalUNC` before you run the script. Every setting is optional.

```lua
shared.finalUNC = {
    Only = {"hookfunction", "Filesystem"},
    Crash = true
}

loadstring(game:HttpGet("https://raw.githubusercontent.com/sevenv1/finalUNC/main/finalUNC.luau"))()
```

| Setting | Default | What it does |
| --- | --- | --- |
| `Only` | `{}` | Runs only these functions or categories |
| `Skip` | `{}` | Leaves out these functions or categories |
| `Extra` | `{}` | Adds your own checks |
| `Debug` | `false` | Tests one function at a time, to find the one that crashes or freezes the game |
| `Crash` | `false` | Also runs checks that can crash a weak executor |
| `Prompt` | `false` | Also asks you what you see, or opens a window and waits for your click or text. The functions for drawings, dialogs, message boxes and the text of the console get a result only with it |
| `Teleport` | `false` | Also tests the teleport queue. The game rejoins after the run. Run finalUNC again to see the result |
| `Seed` | `0` | The number behind all random names, values and orders. 0 takes a new one. The report shows it, so you can repeat a run |
| `Save` | `true` | Saves the full report in `workspace/finalUNC/` |
| `Window` | `true` | Shows the window |

> [!TIP]
> Did the game crash? Run finalUNC again. It tells you which function ran at that moment.

> [!WARNING]
> `Teleport` can clear code that other scripts put in the teleport queue. The check of `cleardrawcache` removes all drawings on the screen, also those of other scripts. Use `Skip = {"cleardrawcache"}` to keep them.

<details>
<summary><b>Add your own checks</b></summary>

<br>

```lua
shared.finalUNC = {
    Extra = {
        ["my function"] = function(Test)
            Test:Equal(myfunction(2), 4, "the result of myfunction")
        end
    }
}
```

`Test` has all the calls that [CONTRIBUTING.md](CONTRIBUTING.md#the-test-object) lists. Your checks do not change the score.

</details>

<details>
<summary><b>Use the results in a script</b></summary>

<br>

```lua
local Results = shared.finalUNCResults

print(Results.Summary.Score)

for Name, Function in Results.Functions do
    print(Name, Function.Status, Function.Passed, Function.Failed)
end
```

</details>

## What it does on your PC

- It writes only in the workspace folder of the executor. Test files have names such as `finalUNC-k3v9x2m7q1w8zb`.
- It deletes only its own test files. First it proves, in a folder that it made, that the executor deletes exactly the path that it gets. If the proof fails, the files stay and the report lists them.
- It restores what it changes: hooks, clipboard, FPS cap, fast flags and the mouse position.
- The report never holds your hardware id, clipboard text, cookies, tokens or IP address.
- Web checks send only test data to public echo servers. One check asks Roblox if a web request carries your login, and reads only the status code.
- Security checks call protected methods without the values that they need, so nothing can happen, even with no protection.

## The lobby

![The finalUNC lobby](assets/lobby.png)

A cabin in a snowy forest, and a full set of fixtures for the test. The source and the place file are in [`place`](place/README.md).

## Build and contribute

[CONTRIBUTING.md](CONTRIBUTING.md) shows how to add a check in a few minutes. You need Python 3.10 or newer. [Rokit](https://github.com/rojo-rbx/rokit) installs the other tools, which are darklua, luau-lsp, StyLua and luau:

```
rokit install
python tools/build.py check
python tools/build.py
```

The first command gets the tools. The second one checks the definitions, the format and the types. The third one writes `finalUNC.luau`.

| Folder | Content |
| --- | --- |
| [`src/Functions`](src/Functions) | One file for each function, sorted by category |
| [`src/Support`](src/Support) | Shared helpers of the categories |
| [`src/Core`](src/Core) | The runner, the `Test` object, the report and the window |
| [`Documentation`](Documentation/README.md) | One page for each function |
| [`place`](place/README.md) | The lobby |

Did finalUNC give a wrong result? Open an [issue](https://github.com/sevenv1/finalUNC/issues) with your executor, its version and the saved report, or tell us on [Discord](https://discord.gg/nvvkcE4dfQ).

## Credits

Thank you to all the people in [credits.md](credits.md).
