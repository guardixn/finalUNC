# debug.info

Returns facts about a function or about a level of the call stack. It is a function of Roblox, and it is here because a small mistake in a new `debug` table breaks many scripts.

**Standard** | [Debug](../README.md#debug)

## Syntax

```luau
debug.info(Target: (...any) -> ...any | number, Options: string): ...any
debug.info(Thread: thread, Level: number, Options: string): ...any
```

## Example

```luau
local function Greet(Name, ...)
    print(debug.info(1, "n")) --> Greet

    return Name
end

Greet("Ada")
print(debug.info(Greet, "a")) --> 1 true
print(debug.info(math.abs, "s")) --> [C]
print(select("#", debug.info(1000, "f"))) --> 0
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function or number | A function, or a level. Level 1 is the function that calls `debug.info`, level 2 is its caller. |
| `Thread` | thread | Reads the levels of this thread and not of the current one. |
| `Options` | string | One letter for each fact that you want. |

| Letter | Result |
| --- | --- |
| `s` | The short source, such as a script path. `[C]` for a C function. |
| `l` | For a level: the line that runs now. For a function: the line of its definition. -1 for a C function. |
| `n` | The name, or an empty string. |
| `a` | Two results: the number of fixed parameters, and `true` if the function accepts `...`. |
| `f` | The function itself. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `...` | ...any | The facts in the order of the letters. `"na"` gives three results: name, count and boolean. A level that does not exist gives no results at all. |

## Behavior

- C functions such as `pcall` count as levels.
- Each coroutine has its own levels. In a new coroutine, level 1 is the body and level 2 does not exist.
- In a suspended thread, level 0 is the C function that yields, and level 1 is the Luau function that called it. A finished thread has no levels.
- If the script is compiled with optimization level 2, Luau can copy a small local function into its caller. Such a function has no level. A function with `...` is never copied.
- Executors that have `setstackhidden` do not show hidden functions here.

## Errors

| When | What happens |
| --- | --- |
| A letter is unknown or appears twice | The function raises an error. |
| The level is negative | The function raises an error. |
| `Target` is not a function, a level or a thread | The function raises an error. |

## How to build it

1. Copy the original function into your `debug` table. Usually this is all.
2. If you must change it, for example to hide frames of the executor, hook the C function.
3. Return each result of the original call.

**Common mistakes**

- A Luau wrapper. It has its own `CallInfo`, so level 1 becomes the wrapper. If you use one, add 1 to each level. A wrapper from `newcclosure` can add more than one frame.
- `return (Original(...))`. The brackets keep only the first result.
- An error or `nil` for a level past the end. Loops that walk the stack wait for no result.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"debug.info"}}
```

**Core checks (5)**

<details>
<summary>level 1 is the function that calls debug.info</summary>

**Expected:** debug.info(1, "f") returns the function that runs now

**How to fix:** Put the function straight in the debug table. If a Luau wrapper replaces it, add 1 to the level, because the wrapper has its own CallInfo

</details>
<details>
<summary>level 2 is the caller of that function</summary>

**Expected:** debug.info(2, "f") returns the function that called the current function

**How to fix:** Level N is L-\>ci - N. Hide only the frames of the executor, never the frames of the script

</details>
<details>
<summary>results follow the order of the options</summary>

**Expected:** "na" returns the name, the parameter count and the variadic flag, and "an" returns the last two first

**How to fix:** Return all results of the original debug.info. A wrapper that keeps one result loses the second value of "a"

</details>
<details>
<summary>level past the end returns no values</summary>

**Expected:** debug.info(10000, "f") returns nothing, so loops that walk the stack can stop

**How to fix:** Return 0 when lua\_getinfo returns 0. Do not raise an error and do not push nil

</details>
<details>
<summary>source of a C function is [C]</summary>

**Expected:** debug.info(math.abs, "s") returns "\[C\]"

**How to fix:** Read short\_src from lua\_getinfo. Check isC before you read the proto, because a C closure has none

</details>

**Edge cases (5)**

<details>
<summary>level gives the line that runs now</summary>

**Expected:** two calls on two lines that follow each other differ by 1, and the function itself gives the line of its definition

**How to fix:** For a level, get the line from savedpc with luaG\_getline. For a function, return linedefined

</details>
<details>
<summary>pcall counts as a level</summary>

**Expected:** below pcall, level 1 is the function, level 2 is pcall and level 3 is the function that called pcall

**How to fix:** Do not skip C frames when you walk L-\>ci. Scripts count pcall when they choose a level

</details>
<details>
<summary>coroutine has its own levels</summary>

**Expected:** in a new coroutine, level 1 is its body and level 2 does not exist

**How to fix:** Walk the CallInfo list of the thread that calls (L), not the list of the main thread or of the thread that resumed it

</details>
<details>
<summary>reads a suspended thread</summary>

**Expected:** with a thread as first argument, level 1 is its suspended Luau function, and a finished thread has no level 1

**How to fix:** If the first argument is a thread, call lua\_getinfo on that thread and read the level from the second argument

</details>
<details>
<summary>bad arguments raise an error</summary>

**Expected:** an unknown option, a repeated option, a negative level and a table as target each raise an error

**How to fix:** Keep the argument checks of the original db\_info. A wrapper in pcall hides them

</details>
<!-- checks:end -->

## See also

- [`debug.getinfo`](debug.getinfo.md): the same facts as a table, and more
- [`debug.isvalidlevel`](debug.isvalidlevel.md): asks if a level exists
- [`setstackhidden`](../Closures/setstackhidden.md): hides a function from the stack
- Roblox docs: <https://create.roblox.com/docs/reference/engine/libraries/debug#info>
