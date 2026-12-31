# isrbxactive

Tells whether the Roblox window has the focus. Call it before you send a key or a click, because input goes to the window in front.

**Standard** | [Input](../README.md#input) | Also named `isgameactive`, `iswindowactive`

## Syntax

```luau
isrbxactive(): boolean
```

## Example

```luau
if isrbxactive() then
    mouse1click()
else
    warn("click the Roblox window first")
end
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsActive` | `boolean` | `true` while the Roblox window is in front |

## Behavior

- The result follows the focus. It changes when the user goes to another window and when the user comes back.
- A minimized window has no focus.
- The call does not wait and does not change the focus.

## How to build it

1. Find the Roblox window one time: use `EnumWindows` and take the visible window whose process id is `GetCurrentProcessId()`.
2. In each call, compare it with `GetForegroundWindow()`.
3. Push the answer with `lua_pushboolean`.

Common mistakes:

- The console window of the executor is taken for the Roblox window.
- The result from the time of the injection is kept.

> [!NOTE]
> A function that always gives `true` is wrong only while another window has the focus. To take the focus away, one check opens the console with `rconsolecreate` for a moment. If the focus stays in the game, the function has no result.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"isrbxactive"}}
```

**Core checks (2)**

<details>
<summary>is false after the focus goes away</summary>

**Expected:** the result is true while Roblox has the focus, and false when the engine reports that another window took it

**How to fix:** Read GetForegroundWindow at each call and compare it with the Roblox window. Do not return a fixed value, and do not keep the result from the time of the injection

</details>
<details>
<summary>is true while Roblox gets mouse input</summary>

**Expected:** the result is true at the moment when Roblox reports a mouse movement

**How to fix:** Compare GetForegroundWindow with the visible top level window of the current process. A console window or the window of the launcher is not the Roblox window

</details>

**Edge cases (1)**

<details>
<summary>is fast and does not wait</summary>

**Expected:** 100 calls finish in one frame, and each one returns a boolean

**How to fix:** Read the foreground window directly in the call. Do not yield the thread and do not list all windows on each call. Find the window handle one time and keep it

</details>
<!-- checks:end -->

## See also

- [keypress](keypress.md): holds a key down
- [mouse1click](mouse1click.md): clicks the left button
- [iskeydown](iskeydown.md): reads one key
