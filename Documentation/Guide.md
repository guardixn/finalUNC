# Guide

## Your first run

```lua
loadstring(game:HttpGet("https://finalunc.cloud/script"))()
```

It works in every game and usually takes less than a minute. Each function ends up in one of these states:

| State | What it means for you |
| --- | --- |
| **Working** | Every check that ran passed. |
| **Partial** | The function works, but an edge case fails. Some scripts will hit it. |
| **Broken** | A core check failed. Scripts can't rely on this function. |
| **Missing** | The executor doesn't have this function. |
| **Skipped** | There was nothing to test: the function is an extra and not there, this game lacks something, or a setting is off. The reason is next to it. |

Click a function to see its checks. The arrows at the top jump from one failure to the next, and the full report is saved in `workspace/finalUNC/`.

> [!TIP]
> Use the [lobby](https://www.roblox.com/games/91616850510630) for the most exact result. It has a known script, Actor, signal and remote for each check. Other games often don't, and then some checks get skipped. In another game, finalUNC asks if you want to join it.

## Fix a failed function

A failed check tells you:

| Line | Meaning |
| --- | --- |
| Worked | The last steps that were still fine, so you see how far the check came |
| Problem | The value or the action that was wrong |
| Expected and Got | The correct result, and what your executor did |
| Error | The Luau error, if the check stopped with one |
| How to fix | The usual cause in the executor, with the Luau structure or the API to look at |
| Fix first | Another broken function that the failed checks use. This failure can go away when you fix that one |

Start with the **Broken** functions and look at **Fix first**. If `writefile` is broken, `readfile` and `appendfile` fail too, because their checks need a file.

Press **Copy** on a check to get the problem, the stack, the fix, and links to the docs and to the code of the check. After you changed your executor, run only this function again. The copied text already has the line for it, with the same seed, so the random values are the same too:

```lua
shared.finalUNC = {Only = {"hookfunction"}, Seed = 482913}
```

Do you think the check is wrong and your executor is right? [Open an issue](https://github.com/sevenv1/finalUNC/issues) with the copied text.

## Let an AI fix it

Press **Copy for AI** after a run and paste the text into the AI that has the source code of your executor. It gets every failed function with the reason, the expected value and the fix. It also gets rules for a real fix, so it doesn't just return the expected value.

The same text is in `workspace/finalUNC/finalUNC-fix-prompt.md`, if your AI works in a folder.

Then press **Run tests** > **Failed functions**. The random values are new in each run, so a hard-coded answer fails the next time.

## Share a result

Press **Share** > **Result link**. The link opens a page with your score, each function, each check, and how to fix the ones that failed. The console prints the same link after each run.

The result itself is packed into the link: the executor and its version, the Roblox version, the date, and the state of each check. Nothing gets uploaded, and nothing about you or your game is in it.

> [!NOTE]
> Anyone can write a link like this by hand, so it proves nothing. If a score matters, ask for a verified link or run the test yourself.

### Verified links

Run finalUNC in the [lobby](https://www.roblox.com/games/91616850510630) and press **Share** > **Verified link**. You get a short link such as `https://finalunc.cloud/7f3kQ2a`.

The server of the lobby checks the result before it saves it, so a verified link is a lot harder to fake than a normal one. It is not impossible, because the test itself runs on the computer of the player.

There is a limit for how many you can save, and very new accounts have to wait a few days. [What the server saves](../SERVER.md) is a short list.

## Standard or all, strict or lenient

Press **Run tests** to choose, or set it before you start:

| Setting | What runs |
| --- | --- |
| nothing | All functions, with every edge case |
| `Standard = true` | Only the functions that every executor should have, and the security checks |
| `Lenient = true` | Only the core checks: does the function work in a normal script? |

```lua
shared.finalUNC = {Standard = true, Lenient = true}
```

Lenient is good for a quick look at what is really broken. Strict finds the rare bugs that users report later. A strict run shows you the lenient score too, so you don't need both.

## Run every single test

Some checks are off by default, because they can crash a weak executor or rejoin the game. To turn them all on, press **Run tests** and pick **Every single test**, or set it before you start:

```lua
shared.finalUNC = {All = true}
```

The teleport checks come last. They wait for a click on **Rejoin now**, so you can copy the results first.

A few checks can still be skipped, and each one tells you why:

- The check needs a second function that your executor doesn't have.
- The executor has two names for one function. It is tested one time.
- The game has no object of that kind. Use the [lobby](https://www.roblox.com/games/91616850510630), it has all of them.
- No script can see if it worked, for example text in the console window.

## When the game crashes or freezes

Run finalUNC again. It writes down what it does, so it can tell you which function ran when the game stopped.

If it names more than one function, test them one at a time:

```lua
shared.finalUNC = {Debug = true}
```

To leave out the function until you fix it:

```lua
shared.finalUNC = {Skip = {"debug.setstack"}}
```

## How the score works

The score is the average of all Standard functions.

| Result | Points |
| --- | --- |
| Working | 1 |
| Partial | The share of its checks that passed |
| Broken or Missing | 0 |
| Skipped | Not counted |

### On a phone or a Mac

finalUNC runs on Windows, macOS, Android and iOS, and it looks at the system before it starts:

- A phone has no mouse, no keyboard, no console window and no file windows. So functions such as `mouse1click`, `keypress` and `rconsoleprint` do not count there when your executor does not have them. When it does have them, they get tested as far as the device allows.
- `messagebox` exists only on Windows, so nobody else loses points for it.
- The protections ask for files that exist on that system, for example `/system/etc/hosts` on Android and `/System/Library/CoreServices/SystemVersion.plist` on macOS and iOS.
- Some protections are about things that only Windows has, such as drive letters. They are skipped everywhere else.

In a lenient run, Partial does not exist: a function works, or it doesn't.

Each function is in one of three groups:

- **Standard**: sUNC, UNC, ThoroughTest or Myriad tests it, or at least 9 of the 12 executors that we compared have it.
- **Extra**: fewer executors have it. It is tested when it is there, and the report says how many work. It never changes the score, so a new idea of one executor costs nobody a point.
- **Security**: protections of the user, with their own score. A protection counts only when there is something to protect. An executor that can't spend Robux needs no block for it.

A few lines in the report need an explanation:

**"12 functions need the finalUNC lobby for the full proof."** The checks passed, but this game has no script that can confirm it from the other side. The score stays the same.

**"Score: none, because the runner failed its own test."** finalUNC tests itself first. Something changed how `pcall`, `task.spawn` or another basic function works, so no result would be right. Join again and run only finalUNC.

## What a full score means for other tests

The Standard has every function that sUNC, UNC, ThoroughTest and Myriad test. We compared our checks with theirs, and where one of them is stricter, finalUNC is as strict. So an executor with 100% in a strict run, and with 100% for Security, should also pass the others. Set `Crash` for this comparison, because a check that did not run proves nothing.

These are the exceptions:

| Where | Why |
| --- | --- |
| `firetouchinterest(A, B, true)` | It starts a touch in the sUNC docs, and Myriad wants it to end one. finalUNC accepts both |
| `debug.getconstant` after the last constant | It gives nil in the sUNC docs, and Myriad wants an error. finalUNC accepts both |
| How well a hook hides from the scripts of a game | ThoroughTest, sUNC and Myriad have a few checks for it. finalUNC tests if functions work, not if a game can notice them |
| Speed | ThoroughTest has a few time limits. A time depends on the PC, so finalUNC has none |

Did you find another one? [Tell us](https://github.com/sevenv1/finalUNC/issues).

## Use the results in a script

The call returns when the run is over. The results are in `shared.finalUNCResults`:

```lua
shared.finalUNC = {Window = false}
loadstring(readfile("finalUNC.luau"))()

local Results = shared.finalUNCResults

print(Results.Executor, Results.Summary.Score, Results.Summary.LenientScore, Results.Link)

for Name, Function in Results.Functions do
    for _, Check in Function.Cases do
        if Check.State == "Failed" then
            warn(`{Name}: {Check.Name}. Expected {Check.Expected}, got {Check.Got}`)
        end
    end
end
```

| Field of a function | Value |
| --- | --- |
| `Status` | `"Working"`, `"Partial"`, `"Broken"`, `"Missing"` or `"Skipped"` |
| `Tier`, `Category` | `"Standard"`, `"Extra"`, `"Security"` or `"Custom"`, and the category |
| `Passed`, `Failed`, `Skipped` | The number of checks |
| `FoundAs` | The name that finalUNC found, for example `syn.request` |
| `Cases` | The checks |

| Field of a check | Value |
| --- | --- |
| `State` | `"Passed"`, `"Failed"`, `"Skipped"` or `"NotRun"` |
| `Level` | `"Core"` or `"Strict"` |
| `What`, `Expected`, `Got`, `Error`, `Stack` | Why it failed |
| `Steps` | The last steps that worked before the failure |
| `Fix` | How to fix it |
| `Reason` | Why it was skipped |
| `IsLeftOut` | True for an edge case in a lenient run |

## Where to start with a new executor

Each step needs the ones before it, and the checks do too:

| Step | Functions | Why first |
| --- | --- | --- |
| 1 | `getgenv`, `loadstring`, `identifyexecutor` | Without them no script starts |
| 2 | `newcclosure`, `iscclosure`, `islclosure`, `checkcaller` | Every hook needs them |
| 3 | `getrawmetatable`, `setreadonly`, `hookfunction`, `hookmetamethod` | Most scripts hook something |
| 4 | `readfile`, `writefile`, `isfile`, `makefolder`, `listfiles` | Settings and assets of scripts |
| 5 | `getgc`, `filtergc`, the `debug` library | Scripts read the game with them |
| 6 | `getconnections`, `firesignal`, `getsenv`, `getscriptbytecode` | Signals and scripts of the game |
| 7 | `request`, `WebSocket.connect`, `Drawing.new` | Web and interface |
| 8 | [Security](README.md#security) and [Vulnerabilities](README.md#vulnerabilities) | Before other people use it |

The section **How to build it** on each page tells you which structures to touch and which mistakes crash the client.

## What it does on your PC

- It writes only in the workspace folder of the executor. Test files have names such as `finalUNC-k3v9x2m7q1w8zb`.
- It deletes only its own test files. Before that it proves, in a folder that it made, that the executor deletes exactly the path that it gets. Without the proof the files stay, and the report lists them.
- It puts back what it changes: hooks, clipboard, FPS cap, fast flags and the mouse position.
- Your hardware id, clipboard text, cookies, tokens and IP address are never in the report or in the AI prompt.
- Web checks send only test data to public echo servers and to `finalunc.cloud`. Three checks ask Roblox if a web request carries your login. They only look if the answer belongs to an account, and never show or save it.
- Security checks call protected methods without the values that they need, so nothing happens even when there is no protection.
