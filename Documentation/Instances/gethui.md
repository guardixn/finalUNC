# gethui

Returns a container for your GUI objects that is not in `PlayerGui`, so game scripts do not find your GUI there.

**Standard** | [Instances](../README.md#instances) | Also named `get_hidden_gui`, `gethiddengui`, `gethiddenui`, `get_hidden_ui`, `get_hui`

## Syntax

```luau
gethui(): BasePlayerGui | Folder
```

## Example

```luau
local Gui = Instance.new("ScreenGui")
Gui.Name = "MyWindow"
Gui.Parent = gethui()

print(gethui():FindFirstChild("MyWindow") == Gui) --> true
Gui:Destroy()
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Container` | `BasePlayerGui \| Folder` | An Instance that can be the parent of a `ScreenGui` |

## Behavior

- A `ScreenGui` in the container shows on the screen.
- Each call gives the same container, but it can be another reference. Compare with [compareinstances](compareinstances.md), not with `==`.
- The class and the place differ: a `Folder` in `CoreGui`, a hidden `BasePlayerGui`, `CoreGui` itself (Lynx) or `CoreGui.RobloxGui` (Real). Do not depend on one of them.

> [!WARNING]
> Do not destroy the container and do not call `ClearAllChildren` on it. Other scripts use it too.

## Errors

| When | What happens |
| --- | --- |
| The container is not ready | Real and Lynx return nil. Wait and try again |

## How to build it

1. Before the first user script runs, make a `Folder` and set its `Parent` to `CoreGui`.
2. Keep it with `lua_ref`.
3. Push that object on each call.

Common mistakes:

- Each call makes a new `Folder`, so a script does not find the GUI that it made earlier.
- `PlayerGui` comes back. Each script of the game can read it.
- The `Folder` has no parent. The GUI exists, but nobody sees it. A `Folder` in a storage service has the same problem.
- User threads have an identity that cannot write to `CoreGui`, so the write to `Parent` raises an error.

## What finalUNC checks

finalUNC puts an image of one pixel into the container and waits until `ImageLabel.IsLoaded` is true. Roblox loads an image only when it draws the label.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"gethui"}}
```

**Core checks (3)**

<details>
<summary>holds a ScreenGui</summary>

**Expected:** a ScreenGui can have the container as its Parent, and FindFirstChild finds it there

**How to fix:** Give user threads an identity that can write to the container, and return an object that can have children. If CoreGui is not ready, wait for it. Do not return nil

</details>
<details>
<summary>shows a GUI on the screen</summary>

**Expected:** Roblox draws a ScreenGui in the container, so ImageLabel.IsLoaded of an image in it becomes true

**How to fix:** Put the container into CoreGui, or use a hidden BasePlayerGui. Roblox does not draw a GUI in a Folder without a parent or in a storage service

</details>
<details>
<summary>container is not in PlayerGui</summary>

**Expected:** a ScreenGui in the container is not a descendant of PlayerGui

**How to fix:** Put the container into CoreGui, or use a hidden BasePlayerGui. Each game script can read PlayerGui

</details>

**Edge cases (2)**

<details>
<summary>each call gives the same container</summary>

**Expected:** a ScreenGui that you add through the first result is found through the second result

**How to fix:** Make the container one time and keep it with lua\_ref. Do not make a new Folder on each call

</details>
<details>
<summary>holds more than a ScreenGui</summary>

**Expected:** a Folder and a Highlight can live in the container, and they are still there in the next frame

**How to fix:** Give back a container that only holds objects, such as a Folder in CoreGui. Do not remove children of another class

</details>
<!-- checks:end -->

## See also

- [cloneref](cloneref.md): keeps your references apart from those of the game
- [getinstances](getinstances.md): lists GUI objects in every container
