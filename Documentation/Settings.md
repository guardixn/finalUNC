# Settings

[Documentation](README.md) | [Guide](Guide.md) | [Writing checks](Writing-checks.md)

Put a table in `shared.finalUNC` before you run the script. You can leave out every field.

```lua
shared.finalUNC = {
    Only = {"hookfunction", "Filesystem"},
    Crash = true
}

loadstring(game:HttpGet("https://raw.githubusercontent.com/sevenv1/finalUNC/main/finalUNC.luau"))()
```

A name or a type that is wrong gives you a message and never stops the run.

## Snippets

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
| `Standard` | `false` | Runs only the functions that every executor should have, and the security checks. The extras are left out. The score stays the same, because extras never count |
| `Lenient` | `false` | Runs only the core checks and leaves out the edge cases. A function works or it doesn't |
| `All` | `false` | Turns on `Crash`, `Prompt` and `Teleport`, waits for checks that hang, and lists each extra that is missing |
| `Only` | `{}` | Runs only these functions or categories |
| `Skip` | `{}` | Leaves out these functions or categories |
| `Crash` | `false` | Also runs checks that can crash a weak executor |
| `Prompt` | `false` | Also asks you what you see, or opens a window and waits for your click. Drawings, dialogs, message boxes and the text of the console get a full result only with it |
| `Teleport` | `false` | Also tests the teleport queue. The game rejoins after the run. Run finalUNC again to see the result |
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
