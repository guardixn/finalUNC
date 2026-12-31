# Guide

[Documentation](README.md) | [Settings](Settings.md) | [Writing checks](Writing-checks.md)

- [Your first run](#your-first-run)
- [Fix a failed function](#fix-a-failed-function)
- [Let an AI fix it](#let-an-ai-fix-it)
- [Share a result](#share-a-result)
- [Standard or all, strict or lenient](#standard-or-all-strict-or-lenient)
- [Run every single test](#run-every-single-test)
- [When the game crashes or freezes](#when-the-game-crashes-or-freezes)
- [How the score works](#how-the-score-works)
- [What a full score means for other tests](#what-a-full-score-means-for-other-tests)
- [Use the results in a script](#use-the-results-in-a-script)
- [Where to start with a new executor](#where-to-start-with-a-new-executor)
- [What it does on your PC](#what-it-does-on-your-pc)

## Your first run

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/sevenv1/finalUNC/main/finalUNC.luau"))()
```

It works in every game and usually takes less than a minute. The window shows each function with one of these states:

| State | What it means for you |
| --- | --- |
| **Working** | Every check that ran passed. |
| **Partial** | The function works, but an edge case fails. Some scripts will hit it. |
| **Broken** | A core check failed. Scripts can't rely on this function. |
| **Missing** | The executor doesn't have this function. |
| **Skipped** | There was nothing to test: the function is an extra and not there, this game lacks something, or a setting is off. The reason is next to it. |

Click a function to see its checks. The arrows at the top jump from one failure to the next. The full report is saved in `workspace/finalUNC/`.

> [!TIP]
> The [finalUNC lobby](https://www.roblox.com/games/91616850510630) gives the most exact result. It has a known script, Actor, signal and remote for each check. In other games, some checks have to be skipped because the game has nothing like that.

## Fix a failed function

A failed check gives you everything you need to find the bug:

| Line | Meaning |
| --- | --- |
| Problem | The value or the action that was wrong |
| Expected and Got | The correct result, and what your executor did |
| Error | The Luau error, if the check stopped with one |
| How to fix | The usual cause in the executor, with the Luau structure or the API to look at |
| Fix first | Another broken function that the failed checks use. This failure can go away when you fix that one |

1. Press **Copy** on the check. You get the problem, the stack, the fix, and links to the page and to the code of the check.
2. Fix your executor.
3. Run only this function again. The copied text has this line ready, with the same seed, so the random values are the same too:

```lua
shared.finalUNC = {Only = {"hookfunction"}, Seed = 482913}
```

Start with **Broken** functions, and look at **Fix first**. If `writefile` is broken, `readfile` and `appendfile` fail too, because their checks need a file.

Do you think the check is wrong and your executor is right? [Open an issue](https://github.com/sevenv1/finalUNC/issues) with the copied text.

## Let an AI fix it

After a run, press **Copy for AI** and paste the text into the AI that has the source code of your executor. The prompt has every failed function with its reason, the expected value, the fix, links to the page and to the code of the check, and the rules for a real fix, so the AI doesn't just return the expected value.

The same text is saved as `workspace/finalUNC/finalUNC-fix-prompt.md`. If your AI works in a folder, give it that file.

Then run the failed functions again: **Run tests**, **Failed functions**. The checks use new random values in each run, so a hard-coded answer fails the next time.

## Share a result

Press **Share**, then **Result link**. You get a link to a page with the score, each function, each check, and how to fix the ones that failed. It has about 90 to 150 characters. The console prints the same link after each run.

The link is short because it is packed, not because it is stored somewhere. It holds the result itself: the name and the version of the executor, the version of Roblox, the date, and the state of each check. Nothing is uploaded, and nothing about you or your game is in it.

> [!NOTE]
> Anyone can write a link like this by hand, so it is not a proof. If a score matters, ask for a verified link, or run the test yourself.

### Verified links

Run finalUNC in the [lobby](https://www.roblox.com/games/91616850510630), then press **Share** and **Verified link**. You get a short link such as `https://finalunc.sevenv1.workers.dev/7f3kQ2a`.

The result goes to the server of the lobby. While finalUNC runs, that server hides random values and looks for effects that only a working function can find or make, so it knows for 47 functions if they really work. It sends the result together with what it saw to a small [web server](../SERVER.md), and that one refuses the result when the two do not fit.

| On the page | What it means |
| --- | --- |
| Verified | The result was made in the lobby, fits to what the lobby saw, and was not changed after that |
| Proven | The lobby server itself saw this function work |
| No mark | The script reported it. The server cannot see functions such as `writefile` or `setclipboard` |

This makes a fake a lot harder, but not impossible: someone can still change the script and lie about the functions without the mark, or about the name of the executor.

What gets saved: the same facts as in a normal link, the names of the proven functions and the time. Your account is not saved with the result. The server only keeps a scrambled form of its number for one day, for the limits: 1 result in a minute, 6 in an hour and 20 in a day. The account must be 3 days old.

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

Use lenient for a quick look, and to find what is really broken. Use strict to find the rare bugs that users report later. A strict run also shows the lenient score, so you don't need both.

## Run every single test

Some checks are off by default, because they can crash a weak executor, ask you a question, or rejoin the game. To turn all of them on, press **Run tests** and pick **Every single test**, or set it before you start:

```lua
shared.finalUNC = {All = true}
```

Stay at the PC. finalUNC asks you what you see on the screen, because no script can see a drawing or a console window. The teleport checks come last. They wait for a click on **Rejoin now**, so you can copy the results first.

With `All`, no setting skips a check. A few can still be skipped, and each one tells you why:

- The check needs a second function that your executor doesn't have.
- The executor has two names for one function. It is tested one time.
- The game has no object of that kind. Use the [lobby](https://www.roblox.com/games/91616850510630), it has all of them.
- You didn't answer the question.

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

In a lenient run, Partial does not exist: a function works, or it doesn't.

Each function is in one of three groups:

- **Standard**: sUNC, UNC, ThoroughTest or Myriad tests it, or at least 9 of the 12 executors that we compared have it.
- **Extra**: fewer executors have it. It is tested when it is there, and the report says how many work. It never changes the score, so a new idea of one executor costs nobody a point.
- **Security**: protections of the user, with their own score. A protection counts only when there is something to protect. An executor that can't spend Robux needs no block for it.

A few lines in the report need an explanation:

**"12 functions need the finalUNC lobby for the full proof."** The checks passed, but this game has no script that can confirm it from the other side. The score stays the same.

**"28 functions need your help for the full proof."** Nobody told finalUNC if the drawing or the window was really there. Set `Prompt = true` and answer the questions.

**"Score: none, because the runner failed its own test."** finalUNC tests itself first. Something changed how `pcall`, `task.spawn` or another basic function works, so no result would be right. Join again and run only finalUNC.

## What a full score means for other tests

The Standard has every function that sUNC, UNC, ThoroughTest and Myriad test. We compared our checks with theirs, and where one of them is stricter, finalUNC is as strict. So an executor with 100% in a strict run, and with 100% for Security, should also pass the others. Set `Crash` and `Prompt` for this comparison, because a check that did not run proves nothing.

These are the exceptions:

| Where | Why |
| --- | --- |
| `firetouchinterest(A, B, true)` | It starts a touch in the sUNC docs, and Myriad wants it to end one. finalUNC accepts both |
| `debug.getconstant` after the last constant | It gives nil in the sUNC docs, and Myriad wants an error. finalUNC accepts both |
| How well a hook hides from the scripts of a game | ThoroughTest, sUNC and Myriad have a few checks for it. finalUNC tests if functions work, not if a game can notice them |
| Speed | ThoroughTest has a few time limits. A time depends on the PC, so finalUNC has none |

Did you find another one? [Tell us](https://github.com/sevenv1/finalUNC/issues), and it gets fixed or listed here.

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
- Web checks send only test data to public echo servers. One check asks Roblox if a web request carries your login, and reads only the status code.
- Security checks call protected methods without the values that they need, so nothing happens even when there is no protection.
