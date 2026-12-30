# wrapclosure

Wraps a function in a new function of the same type. A C function gets a C wrapper, and a Luau function gets a Luau wrapper, so the script does not have to choose between `newcclosure` and `newlclosure`.

**Optional** | [Closures](../README.md#closures) | Also named `wrap_closure`

## Syntax

```luau
wrapclosure<A..., R...>(Target: (A...) -> R...): (A...) -> R...
```

## Example

```luau
local Wrapped = wrapclosure(math.abs)

print(Wrapped(-3)) --> 3
print(iscclosure(Wrapped)) --> true
print(iscclosure(wrapclosure(function() end))) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function to wrap |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Wrapper` | `(...any) -> ...any` | A new function that calls `Target` |

## Behavior

- `iscclosure` gives the same answer for the wrapper and for `Target`.
- All arguments and results go through, with `nil` in the middle and at the end.
- A wrapped Luau function can yield.
- The wrapper is another function than `Target`, so a hook on the wrapper does not change `Target`.

Lynx and Velocity document it. If Lynx cannot make the wrapper, it returns the error value and raises no error.

## Errors

| When | What happens |
| --- | --- |
| `Target` is not a function | Lynx returns the error value. Velocity does not say. |

## How to build it

Read `isC` of the closure. Call your code for `newcclosure` if it is 1 and your code for `newlclosure` if it is 0. No other code is necessary.

If your `newcclosure` returns a C function unchanged, make a real wrapper here. finalUNC reads the type of the wrapper with the `debug.info` of a game script.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"wrapclosure"}}
```

**Core checks (3)**

<details>
<summary>keeps the type of the function</summary>

**Expected:** for debug.info of a game script, the wrapper of string.reverse is a C function, and the wrapper of a Luau function is a Luau function

**How to fix:** Read isC of the target. Use newcclosure for a C function and newlclosure for a Luau function

</details>
<details>
<summary>passes all values</summary>

**Expected:** the wrapper gives the results of the function, with nil in the middle and at the end

**How to fix:** Call the target with the real number of arguments and return all results (LUA\_MULTRET)

</details>
<details>
<summary>makes a new function</summary>

**Expected:** the wrapper of a Luau function is not the function itself

**How to fix:** Do not return the argument, because a hook on the wrapper would then also change the function

</details>

**Edge cases (1)**

<details>
<summary>a yield goes through</summary>

**Expected:** task.wait works in a wrapped Luau function, and the results arrive after the wait

**How to fix:** A Luau wrapper that calls its target with a normal CALL instruction can yield without more code

</details>
<!-- checks:end -->

## See also

- [`newcclosure`](newcclosure.md): wraps a Luau function in a C closure that behaves the same
- [`newlclosure`](newlclosure.md): wraps any function in a new Luau closure that calls it
- [`clonefunction`](clonefunction.md): makes a separate copy of a function, so a hook on one does not change the other
- [`iscclosure`](iscclosure.md): tells whether a function is native code
