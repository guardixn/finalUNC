# CallerFilter.new

Makes a call filter that asks who makes the call: the executor or the game. It is `checkcaller` as a filter, so a hook can ignore the calls of your own scripts.

**Optional** | [Closures](../README.md#closures)

## Syntax

```luau
CallerFilter.new(Invert: boolean?): CallerFilter
```

## Example

```luau
local Original

Original = hookmetamethod(game, "__namecall", function(Self, ...)
    warn("the game calls FireServer of", Self:GetFullName())

    return Original(Self, ...)
end, true, AllFilter.new({
    NamecallFilter.new("FireServer"),
    CallerFilter.new(true)
}))
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Invert` | `boolean?` | `false` matches calls of the executor, `true` matches all other calls. The default on Athena is `false`. Lynx needs the argument. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Filter` | `CallerFilter` | A filter object for `hookfunction`, `hookmetamethod`, `oth.hook` or `getfilter` |

## Behavior

- The filter looks at the running thread, like [`checkcaller`](checkcaller.md).
- It gives the correct answer also after `task.wait`, and in threads that your script starts.
- Most hooks need `CallerFilter.new(true)`: they watch the game and leave your own calls alone.

The filter object has these properties:

| Property | Type | Description |
| --- | --- | --- |
| `Invert` | `boolean` | The argument |

## Errors

An argument that is not a boolean raises an error on Athena. Lynx does not document it.

## How to build it

Use the same function as `checkcaller`: read the mark of the thread from the extra space of the `lua_State`. Then compare it with `Invert`.

- Do not look at the running closure. The function with the filter is always executor code.
- In `oth.hook`, ask about the thread that made the call and not about the hook thread.

finalUNC calls the filter on a thread of a game script, and in a coroutine that such a thread made. In the lobby a script does this, and in other games the default control scripts do it.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"CallerFilter.new"}}
```

**Core checks (2)**

<details>
<summary>knows your own calls</summary>

**Expected:** a call of your script goes to the hook with false, and to the original with true

**How to fix:** Ask the same question as checkcaller: does the thread that makes the call belong to the executor? Then compare the answer with Invert

</details>
<details>
<summary>knows calls of the game</summary>

**Expected:** a call of a game script goes to the original with false, and to the hook with true, also in a coroutine that the game script made

**How to fix:** Look at the thread and not at the function. The function that getfilter returns is always executor code

</details>

**Edge cases (2)**

<details>
<summary>works after a wait</summary>

**Expected:** the thread of your script still counts as yours after task.wait

**How to fix:** Read the mark of the thread that calls. A global flag from the start of the script is wrong when the scheduler resumes the thread

</details>
<details>
<summary>shows its setting</summary>

**Expected:** Invert gives true or false

**How to fix:** Answer this name in \_\_index of the filter object

</details>
<!-- checks:end -->

## See also

- [`checkcaller`](checkcaller.md): tells whether the current code runs on an executor thread, so a hook can separate your calls from game calls
- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`AllFilter.new`](AllFilter.new.md): makes a call filter that matches when every filter in a list matches
- [`isexecutorthread`](../Threads/isexecutorthread.md): tells if a thread belongs to the executor and not to a script of the game
