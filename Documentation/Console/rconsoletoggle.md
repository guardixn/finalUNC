# rconsoletoggle

Hides a visible console window and shows a hidden one. It suits a key bind that opens and closes the console.

**Optional** | [Console](../README.md#console) | Also named `consoletoggle`

## Syntax

```luau
rconsoletoggle(): ()
```

## Example

```luau
local UserInputService = game:GetService("UserInputService")

rconsolecreate()
UserInputService.InputBegan:Connect(function(Input)
    if Input.KeyCode == Enum.KeyCode.F4 then
        rconsoletoggle()
    end
end)
```

## Behavior

- Two calls bring back the first state.
- If there is no console, executors differ. Volt shows one, and Lynx leaves it closed. Call `rconsolecreate` first.

## How to build it

1. Get the window with `GetConsoleWindow`.
2. Ask `IsWindowVisible` in each call.
3. Call `ShowWindow` with `SW_HIDE` or `SW_SHOW`.

Common mistakes:

- An own flag that changes only here. After `rconsolecreate` or `rconsolehide`, the next toggle does nothing.

> [!NOTE]
> A script cannot see the window, and a flag in a Luau script can imitate this function and `rconsolehidden` together. So the result counts only if Roblox reports that it got the focus back after the first call and lost it after the second one, or if you answer a question with `Prompt = true`.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"rconsoletoggle"}}
```

**Core checks (3)**

<details>
<summary>you see that the window goes and comes back</summary>

**Expected:** you do not see the console window after the first call, and you see it after the second call

**How to fix:** Change the real window with ShowWindow. A flag that only rconsolehidden reads changes nothing on the screen

</details>
<details>
<summary>hides an open console</summary>

**Expected:** rconsolehidden changes from false to true

**How to fix:** Read IsWindowVisible(GetConsoleWindow()) in each call and hide the window when it is true. An own flag is wrong after rconsolecreate

</details>
<details>
<summary>shows a hidden console</summary>

**Expected:** a second call changes rconsolehidden from true to false

**How to fix:** Call ShowWindow with SW\_SHOW when the window is hidden, and create the console when there is none

</details>

**Edge cases (1)**

<details>
<summary>returns nothing</summary>

**Expected:** the call gives no value back

**How to fix:** Return 0 from the C function. Scripts use rconsolehidden to read the state

</details>
<!-- checks:end -->

## See also

- [rconsolehidden](rconsolehidden.md): reads the state
- [rconsolehide](rconsolehide.md): only hides
- [rconsolecreate](rconsolecreate.md): opens the window
