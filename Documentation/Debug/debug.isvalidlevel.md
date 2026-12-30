# debug.isvalidlevel

Tells if a level of the call stack exists. Use it to walk the stack without an error at the end.

**Standard** | [Debug](../README.md#debug) | Also named `debug.validlevel`, `isvalidlevel`, `validlevel`

## Syntax

```luau
debug.isvalidlevel(Level: number, Thread: thread?): boolean
```

## Example

```luau
print(debug.isvalidlevel(1)) --> true
print(debug.isvalidlevel(100000)) --> false

coroutine.wrap(function()
    print(debug.isvalidlevel(1), debug.isvalidlevel(2)) --> true false
end)()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Level` | number | Level 1 is the function that makes the call, level 2 is its caller. |
| `Thread` | thread? | Another thread to look at. Volt, Athena and Lynx document it. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsValid` | boolean | `true` if the level exists. |

## Behavior

- The numbers are those of `debug.info`. The result is `true` when `debug.info(Level, "f")` gives a function.
- C functions such as `pcall` count.
- In a coroutine, only its own levels exist.
- The result for level 0 is not defined.

## Errors

| When | What happens |
| --- | --- |
| The level is past the end | No error. The result is `false`. |
| The level is negative | `false`, or an error in some executors. |

## How to build it

The test is `Level >= 0 && Level < L->ci - L->base_ci`. Use the `L` that calls your function, because each thread has its own stack.

**Common mistakes**

- A fixed limit such as 200.
- A Luau function. It adds a level, so each result is one too high.
- An error for a level past the end. The function exists to prevent that error.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"debug.isvalidlevel"}}
```

**Core checks (2)**

<details>
<summary>separates valid and invalid levels</summary>

**Expected:** level 1 gives true and level 100000 gives false

**How to fix:** Return true if the level is smaller than L-\>ci - L-\>base\_ci. For a level past the end, return false and not an error

</details>
<details>
<summary>coroutine has only its own levels</summary>

**Expected:** in a new coroutine, level 1 gives true and level 2 gives false

**How to fix:** Count the CallInfo entries of the thread that calls (L). Level 0 is your own C function, so do not count from 0

</details>

**Edge cases (3)**

<details>
<summary>agrees with debug.info</summary>

**Expected:** for levels 1 to 30, the result is true exactly when debug.info finds a function

**How to fix:** Use the same count of levels as debug.info, with C functions such as pcall and without the hidden functions

</details>
<details>
<summary>counts each call</summary>

**Expected:** five more nested calls make exactly five more valid levels

**How to fix:** Compute the limit from L-\>ci at each call. Do not use a fixed limit such as 200, and do not save the depth

</details>
<details>
<summary>negative level is not valid</summary>

**Expected:** level -1 gives false or an error

**How to fix:** Check that the level is not below 0. Without the check, L-\>ci - level points after the current CallInfo

</details>
<!-- checks:end -->

## See also

- [`debug.info`](debug.info.md): gives facts about a level
- [`debug.getstack`](debug.getstack.md): reads the values of a level
- Volt docs: <https://volt.rs/docs/debug/validlevel>
