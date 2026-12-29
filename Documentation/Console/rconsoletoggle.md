# rconsoletoggle

Hides a visible console window and shows a hidden one. It suits a key bind that opens and closes the console.

**Extended** | Console | Alias: `consoletoggle`

## Syntax

```luau
rconsoletoggle(): ()
```

## Parameters

None.

## Returns

Nothing.

## Behavior

- Two calls bring back the first state.
- If there is no console, executors differ. Volt shows one, and Lynx leaves it closed. Call `rconsolecreate` first.

## Errors

None.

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

## Notes for executor developers

1. Get the window with `GetConsoleWindow`.
2. Ask `IsWindowVisible` in each call.
3. Call `ShowWindow` with `SW_HIDE` or `SW_SHOW`.

Common mistakes:

- An own flag that changes only here. After `rconsolecreate` or `rconsolehide`, the next toggle does nothing.

> [!NOTE]
> A script cannot see the window, and a flag in a Luau script can imitate this function and `rconsolehidden` together. So the result counts only if Roblox reports that it got the focus back after the first call and lost it after the second one, or if you answer a question with `Prompt = true`.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| you see that the window goes and comes back | Core | you do not see the console window after the first call, and you see it after the second call | Change the real window with ShowWindow. A flag that only rconsolehidden reads changes nothing on the screen |
| hides an open console | Core | rconsolehidden changes from false to true | Read IsWindowVisible(GetConsoleWindow()) in each call and hide the window when it is true. An own flag is wrong after rconsolecreate |
| shows a hidden console | Core | a second call changes rconsolehidden from true to false | Call ShowWindow with SW_SHOW when the window is hidden, and create the console when there is none |
| returns nothing | Strict | the call gives no value back | Return 0 from the C function. Scripts use rconsolehidden to read the state |
<!-- checks:end -->

## See also

- [rconsolehidden](rconsolehidden.md): reads the state
- [rconsolehide](rconsolehide.md): only hides
- [rconsolecreate](rconsolecreate.md): opens the window
