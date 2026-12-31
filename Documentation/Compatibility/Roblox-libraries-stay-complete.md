# Roblox libraries stay complete

Executors add functions to `debug` and other libraries. The functions of Roblox in the same tables must stay, because scripts use them for errors, profiling and copies.

**Standard** | [Compatibility](../README.md#compatibility) | no global function

## Syntax

```luau
debug.traceback(): string
debug.info(Level: number, Options: string): ...any
debug.profilebegin(Label: string): ()
debug.profileend(): ()
debug.setmemorycategory(Tag: string): string
debug.resetmemorycategory(): ()
```

## Example

```luau
local function Load()
    error("the file is damaged", 0)
end

local Success, Result = xpcall(Load, function(Problem)
    return `{Problem}\n{debug.traceback()}`
end)

print(Success) --> false
print(string.find(Result, "the file is damaged") ~= nil) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Level` | `number` | The level on the call stack. 1 is the running function |
| `Options` | `string` | One letter for each result, such as `l` for the line |
| `Label` | `string` | The name in the MicroProfiler |
| `Tag` | `string` | The name in the memory statistics |

## Returns

The results are those of Roblox. An executor does not change them.

## Behavior

- The six functions above exist in a script of the executor and run without an error.
- Each function in `bit32`, `buffer`, `coroutine`, `debug`, `math`, `os`, `string`, `table`, `task`, `utf8` and `vector` of the game is in the same library of the executor. finalUNC reads the libraries of the game in the globals of a game script.
- The globals of the Roblox docs are there too, with the old ones such as `wait`, `spawn` and `elapsedTime`. finalUNC only asks for a global that the game itself has.
- The executor can add functions and can replace a function with its own version. Only a missing function is a failure.

## How to build it

1. When the executor starts, copy each library with `table.clone`.
2. Add your own functions to the copy.
3. Put the copy in the executor globals, and leave the table of the game as it was.

Common mistakes:

- `luaL_register` with a new `debug` table. It has only your functions, and `debug.traceback` is nil.
- An environment without the game globals behind it. `__index` of the executor globals must lead to them.
- A fixed list of names to copy. Roblox adds functions with new versions of Luau, and the list misses them.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Roblox libraries stay complete"}}
```

**Core checks (1)**

<details>
<summary>the debug library keeps the Roblox functions</summary>

**Expected:** traceback, info, profilebegin, profileend, setmemorycategory and resetmemorycategory work in a script of the executor

**How to fix:** Copy each entry of the debug table of the game first, then add getupvalue and your other functions to the copy. A new empty table loses the functions of Roblox

</details>

**Edge cases (2)**

<details>
<summary>no library lost a function</summary>

**Expected:** each other function in a library of the game is also in the same library of the executor

**How to fix:** Make your copy of a library with table.clone when the executor starts, and do not keep a fixed list of names. Roblox adds functions with new versions of Luau

</details>
<details>
<summary>no global of Roblox is gone</summary>

**Expected:** each global of the Roblox docs that a game script has, such as wait, tick, require or Vector3, is also there in a script of the executor

**How to fix:** Give the executor globals a metatable with the globals of the game as \_\_index, and do not copy a list of names. Old scripts still use deprecated globals such as spawn, delay and elapsedTime

</details>
<!-- checks:end -->

## See also

- [debug.info](../Debug/debug.info.md): information about a function
- [Game globals stay separate](../Vulnerabilities/Game-globals-stay-separate.md): why you must not change the table of the game
- [getrenv](../Environment/getrenv.md): the globals of the game
