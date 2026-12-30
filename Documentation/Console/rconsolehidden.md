# rconsolehidden

Tells whether the console window is hidden. It is the only way for a script to know the state of the console.

**Optional** | [Console](../README.md#console) | Also named `consolehidden`

## Syntax

```luau
rconsolehidden(): boolean
```

## Example

```luau
rconsolecreate()
task.wait(0.5)
print(rconsolehidden()) --> false

rconsolehide()
task.wait(0.5)
print(rconsolehidden()) --> true
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsHidden` | `boolean` | `true` if the console is hidden or closed, `false` if it is visible |

## Behavior

- A console that was closed or never opened counts as hidden.
- The call only reads. It does not change the window and does not wait.
- Some executors open the window on another thread, so the result can change a few frames after `rconsolecreate`.

## How to build it

1. Call `GetConsoleWindow`. If it is NULL, return `true`.
2. If not, return the opposite of `IsWindowVisible`.
3. Push the answer with `lua_pushboolean`.

Common mistakes:

- A flag of your own, which is wrong after another function or the user changes the window.
- The number from Windows is pushed as it is. In Luau, 0 is a true value.

> [!NOTE]
> A flag in a Luau script can imitate this function. So the result counts only if it changes together with the focus that Roblox reports when the console opens and closes, or if it says the same as you with `Prompt = true`.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"rconsolehidden"}}
```

**Core checks (3)**

<details>
<summary>says the same as you</summary>

**Expected:** the result is false while you see the console window, and true while you do not see it

**How to fix:** Ask Windows for the state of the window in each call. A flag of your own is wrong when the window did not open

</details>
<details>
<summary>false while the console is open</summary>

**Expected:** the result is false after rconsolecreate

**How to fix:** Return the opposite of IsWindowVisible(GetConsoleWindow()) as a boolean. Do not return a flag that only rconsolehide changes

</details>
<details>
<summary>true after the console closes</summary>

**Expected:** the result is true after rconsoledestroy

**How to fix:** Treat a closed console like a hidden one. GetConsoleWindow gives NULL when there is no console, and then the answer is true

</details>

**Edge cases (1)**

<details>
<summary>a read does not change the window</summary>

**Expected:** three reads in three frames give the same result

**How to fix:** Only read the state. A version that shares code with rconsoletoggle changes the window with each call

</details>
<!-- checks:end -->

## See also

- [rconsolecreate](rconsolecreate.md): opens the window
- [rconsolehide](rconsolehide.md): hides it
- [rconsoletoggle](rconsoletoggle.md): changes the state
