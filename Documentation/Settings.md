# Settings

Put a table in `shared.finalUNC` before you run the script. Leave out what you don't need.

```lua
shared.finalUNC = {
    Only = {"hookfunction", "Filesystem"},
    Crash = true
}

loadstring(game:HttpGet("https://finalunc.cloud/script"))()
```

If you mistype a name, you get a message and the run goes on.

## Common ones

| I want to | Setting |
| --- | --- |
| Test only the standard | `{Standard = true}` |
| See only if functions work at all | `{Lenient = true}` |
| Run every single test | `{All = true}` |
| Test one function | `{Only = {"hookfunction"}}` |
| Test a category | `{Only = {"Filesystem", "Crypt"}}` |
| Leave something out | `{Skip = {"cleardrawcache"}}` |
| Find out what crashes the game | `{Debug = true}` |
| Get the same random values again | `{Seed = 482913}`, the number is in the report |
| Run without a window, for a script or a build server | `{Window = false}` |

## Which checks run

| Setting | Default | What it does |
| --- | --- | --- |
| `Standard` | `false` | Runs only the functions that every executor should have, and the security checks. The score stays the same, because the extras never count |
| `Lenient` | `false` | Leaves out the edge cases. A function works or it doesn't |
| `All` | `false` | Turns on `Crash` and `Teleport`, waits for checks that hang, and lists each extra that is missing |
| `Only` | `{}` | Runs only these functions or categories |
| `Skip` | `{}` | Leaves out these functions or categories |
| `Crash` | `false` | Also runs checks that can crash a weak executor |
| `Prompt` | `false` | Also tests functions that open a window and wait for your click, such as file dialogs and message boxes. No other setting turns this on |
| `Teleport` | `false` | Also tests the teleport queue. The game rejoins after the run, and you run finalUNC again to see the result |
| `Custom` | `{}` | Adds your own checks, see below |

> [!WARNING]
> `Teleport` can clear code that other scripts put in the teleport queue. The check of `cleardrawcache` removes all drawings on the screen, also those of other scripts.

## How they run

| Setting | Default | What it does |
| --- | --- | --- |
| `Debug` | `false` | Tests one function at a time and writes down each check |
| `Seed` | `0` | The number behind all random names, values and orders. 0 takes a new one |
| `Save` | `true` | Saves the report and the AI prompt in `workspace/finalUNC/` |
| `Window` | `true` | Shows the window |
| `Invite` | `true` | Outside of the official game, asks one time if you want to join it. Without an answer the test starts after 20 seconds |

## Your own checks

```lua
shared.finalUNC = {
    Custom = {
        ["my function"] = function(Test)
            Test:Equal(myfunction(2), 4, "the result of myfunction")
        end
    }
}
```

They show up in the window under "Your checks" and don't change the score. [Writing checks](Writing-checks.md#the-test-object) lists everything that `Test` can do.
