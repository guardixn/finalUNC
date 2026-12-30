# debug

The library `debug` as executor scripts see it. An executor adds its own functions to it, and everything that Roblox put there must stay.

**Standard** | [Debug](../README.md#debug)

## Syntax

```luau
debug.traceback(Message: string?, Level: number?): string
debug.info(Target: (...any) -> ...any | number, Options: string): ...any
debug.profilebegin(Label: string): ()
debug.profileend(): ()
debug.setmemorycategory(Name: string): string
debug.resetmemorycategory(): ()
```

## Example

```luau
local function Load()
    error("no connection")
end

local _, Trace = xpcall(Load, function(Problem)
    return debug.traceback(Problem, 2)
end)

print(string.find(Trace, "no connection") ~= nil) --> true

debug.profilebegin("Load")
debug.profileend()
print(type(debug.getinfo)) --> function
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Message` | string? | Text before the call stack. |
| `Level` | number? | The level where the text starts. |
| `Target`, `Options` |  | See the page of `debug.info`. |
| `Label` | string | The name that the MicroProfiler shows. |
| `Name` | string | The name of the memory category of the thread. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `traceback` | string | The call stack as text. |
| `info` | ...any | The facts that you asked for. |
| `setmemorycategory` | string | The category that the thread had before. |

## Behavior

- Script hubs print `debug.traceback()` in their error handlers. If it is missing, the user sees a second error and not the first one.
- `profilebegin` and `profileend` often run on each frame, so a missing one stops a whole loop.
- The same rule holds for each other library. If you replace `buffer` or `task`, all functions of the original must be in the new table.
- The game sees its own `debug` table, without the functions of the executor.

## Errors

None of these calls raises an error with correct arguments.

## How to build it

1. Copy the `debug` table of the game globals with a loop or `table.clone`.
2. Add your own functions to the copy.
3. Freeze the copy if you want, and store it as `debug` in the `getgenv` table.

> [!WARNING]
> Do not add your functions to the table of the game. Each game script could find `debug.getupvalue` there and detect the executor.

**Common mistakes**

- A new table that has only the functions of the executor.
- A list of names for the copy. Roblox adds functions, and the list becomes old.
- `setmemorycategory` on another thread. It belongs to the thread that calls.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"debug"}}
```

**Core checks (3)**

<details>
<summary>traceback and info still work</summary>

**Expected:** debug.traceback() gives a string and debug.info(1, "l") gives a number

**How to fix:** Start your debug table with table.clone of the table of Roblox and then add your own functions. Script hubs print debug.traceback() in their error handlers

</details>
<details>
<summary>profiler labels work</summary>

**Expected:** debug.profilebegin and debug.profileend raise no error

**How to fix:** Copy both functions from the debug table of Roblox. A script that opens a label calls them on each frame, so a missing one stops the script

</details>
<details>
<summary>memory categories work</summary>

**Expected:** debug.setmemorycategory and debug.resetmemorycategory raise no error

**How to fix:** Copy both functions from the debug table of Roblox. They work on the thread that calls, so do not run them in another thread

</details>

**Edge cases (2)**

<details>
<summary>keeps each function of the game library</summary>

**Expected:** each function name in getrenv().debug is also a function in debug

**How to fix:** Copy the table with a loop and not from a list of names. Roblox adds functions, and a list becomes old

</details>
<details>
<summary>the other libraries are complete too</summary>

**Expected:** each function in the libraries of the game, such as buffer and task, is also there for executor scripts

**How to fix:** Let the executor globals inherit from the game globals. If you replace a library to add functions, start with a clone of the original table

</details>
<!-- checks:end -->

## See also

- [`debug.info`](debug.info.md): has its own checks
- [`debug.getinfo`](debug.getinfo.md): the same facts as a table
- [`getrenv`](../Environment/getrenv.md): gives the original table
- Roblox docs: <https://create.roblox.com/docs/reference/engine/libraries/debug>
