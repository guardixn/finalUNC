# rconsolehide

Hides the console window without closing it. Use it when the user wants the window out of the way, but still needs its text later.

**Standard** | [Console](../README.md#console) | Also named `consolehide`

## Syntax

```luau
rconsolehide(): ()
```

## Example

```luau
rconsolecreate()
rconsoleprint("Read this later\n")
rconsolehide()

task.wait(3)
rconsoleshow() -- the window is back, with the text
```

## Behavior

- The console still exists. `rconsoleshow` brings back the same window with the same text.
- A second call changes nothing.
- In Volt, `rconsoledestroy` is another name for this function. In Real, Athena and Lynx, the two functions differ.

## How to build it

1. Get the window with `GetConsoleWindow`. If it is NULL, return.
2. Call `ShowWindow` with `SW_HIDE`.
3. Leave the console attached, and keep its handles and its input.

Common mistakes:

- `FreeConsole` is called. It deletes the text, and the next window is empty.
- The function is an alias of `rconsoletoggle`, so a second call shows the window.

> [!NOTE]
> A script cannot see the window, and a flag in a Luau script can imitate this function and `rconsolehidden` together. So the result counts only if Roblox reports that it lost the focus when the console opened and got it back after this call.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"rconsolehide"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (2)**

<details>
<summary>hides the console window</summary>

**Expected:** rconsolehidden changes from false to true after the call

**How to fix:** Call ShowWindow with SW\_HIDE on the window from GetConsoleWindow

</details>
<details>
<summary>rconsoleshow brings it back</summary>

**Expected:** rconsolehidden is false again after rconsolehide and then rconsoleshow

**How to fix:** Keep the console attached while it is hidden. In rconsoleshow, call ShowWindow with SW\_SHOW on the same window

</details>

**Edge cases (1)**

<details>
<summary>a second call keeps it hidden</summary>

**Expected:** two calls in a row raise no error, and the console is still hidden

**How to fix:** Do not share the code of rconsoletoggle. SW\_HIDE on a hidden window changes nothing, so no state of your own is needed

</details>
<!-- checks:end -->

## See also

- [rconsoledestroy](rconsoledestroy.md): closes the window
- [rconsoletoggle](rconsoletoggle.md): switches between hidden and visible
- [rconsolehidden](rconsolehidden.md): reads the state
