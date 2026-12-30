# getfilter

Makes a function that sends each call to one of two functions. A call filter decides, in native code, before any Luau code runs. Use it to test a filter, or to give a filter to a function that does not accept one.

**Optional** | [Closures](../README.md#closures)

## Syntax

```luau
getfilter(Filter: Filter, Original: (...any) -> ...any, Hook: (...any) -> ...any): (...any) -> ...any
```

## Example

```luau
local function Allow(...)
    return ...
end

local function Block()
    return "blocked"
end

local Guarded = getfilter(ArgumentFilter.new(1, "secret"), Allow, Block)

print(Guarded("hello")) --> hello
print(Guarded("secret")) --> blocked
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Filter` | `Filter` | An object from one of the ten filter classes |
| `Original` | `(...any) -> ...any` | Runs when the filter does not match |
| `Hook` | `(...any) -> ...any` | Runs when the filter matches |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Route` | `(...any) -> ...any` | A function that evaluates the filter on each call and then runs one of the two functions |

## Behavior

- Both functions get all arguments of the call, and the caller gets all their results. `nil` values keep their place.
- Both functions can yield.
- An error in one of the functions reaches the caller unchanged.
- The filter sees the live call: its arguments, their number, the method name and the calling thread.

These classes make filters:

| Class | Matches when |
| --- | --- |
| [`ArgumentFilter`](ArgumentFilter.new.md) | One argument is equal to a value |
| [`TypeFilter`](TypeFilter.new.md) | One argument has a type |
| [`InstanceTypeFilter`](InstanceTypeFilter.new.md) | One argument is an Instance of a class |
| [`UserdataTypeFilter`](UserdataTypeFilter.new.md) | One argument is a userdata of the same kind as an example |
| [`ArgCountFilter`](ArgCountFilter.new.md) | The call has an exact number of arguments |
| [`NamecallFilter`](NamecallFilter.new.md) | A method with this name is called |
| [`CallerFilter`](CallerFilter.new.md) | The executor makes the call, or the game does |
| [`AllFilter`](AllFilter.new.md) | Every filter in a list matches |
| [`AnyFilter`](AnyFilter.new.md) | At least one filter in a list matches |
| [`NotFilter`](NotFilter.new.md) | Another filter does not match |

Synapse V3, Athena and Lynx document this library. Madium takes filters in its hook functions.

## Errors

| When | What happens |
| --- | --- |
| `Filter` is not a filter | An error |
| `Original` or `Hook` is not a function | An error |

## How to build it

1. Make a C closure with three upvalues: the filter and both functions. The garbage collector then keeps them alive.
2. When it is called, evaluate the filter on the arguments between `L->base` and `L->top`. Do not push anything first, or the argument count is wrong.
3. Put the chosen function below the arguments and call it with `LUA_MULTRET`. Give the closure a continuation, so that the function can yield. `luaL_callyieldable` handles the yield.
4. Build the filter argument of `hookfunction` from the same parts. The original is the function that `hookfunction` returns.

> [!TIP]
> A `__namecall` hook on `game` runs for each method call of the game. With a filter, most calls cost one comparison and never enter Luau.

> [!WARNING]
> Common mistakes:
>
> - The two functions are in the wrong order. The original comes first.
> - The filter does a namecall of its own, which replaces `L->namecall` before the hook reads it.
> - A filter that contains itself never ends. Set a limit for the depth.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getfilter"}}
```

**Core checks (2)**

<details>
<summary>sends each call to the right function</summary>

**Expected:** a call that the filter matches runs the third argument, and each other call runs the second

**How to fix:** Make a C closure that evaluates the filter with the live arguments and then calls one of the two functions. The order is filter, original, hook

</details>
<details>
<summary>keeps the number of values</summary>

**Expected:** nil in the middle and at the end stays, for the arguments and for the results, on both sides

**How to fix:** Forward lua\_gettop(L) arguments and return LUA\_MULTRET results. A count that stops at nil loses values

</details>

**Edge cases (5)**

<details>
<summary>both functions can wait</summary>

**Expected:** task.wait works in the hook and in the original, and the results arrive after the wait

**How to fix:** Give the C closure a continuation that returns the results of the finished call. Without it, a yield raises an error

</details>
<details>
<summary>errors arrive unchanged</summary>

**Expected:** a table that one of the functions raises arrives as the same table

**How to fix:** Do not catch the error. If you must, raise the same value again with lua\_error and do not turn it into a string

</details>
<details>
<summary>keeps its functions alive</summary>

**Expected:** after a garbage collection, the route still runs both functions, although the script holds only the route

**How to fix:** Hold the filter and both functions in upvalues of the C closure or in registry references. The collector does not see a raw pointer

</details>
<details>
<summary>gives a function of the executor</summary>

**Expected:** isexecutorclosure gives true for the result

**How to fix:** Register the C closure as your own function, as newcclosure does with its wrapper

</details>
<details>
<summary>refuses bad arguments</summary>

**Expected:** a table as the filter and a missing hook raise an error

**How to fix:** Check all three arguments before you make the function. A mistake that shows only in the first call is hard to find

</details>
<!-- checks:end -->

## See also

- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
- [`hookmetamethod`](hookmetamethod.md): replaces a metamethod of an object, and returns a function that still runs the original metamethod
- [`oth.hook`](../Threads/oth.hook.md): hooks a C function so that the hook runs on its own thread and not on the thread of the caller
- [`ArgumentFilter.new`](ArgumentFilter.new.md): makes a call filter that matches when one argument is equal to a value
- [`NamecallFilter.new`](NamecallFilter.new.md): makes a call filter that matches when a method with a given name is called
