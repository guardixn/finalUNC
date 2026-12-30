# saveplace

Writes the complete place to a Roblox place file in the workspace folder. It is the same as `saveinstance(game, Options)`.

**Optional** | [Scripts](../README.md#scripts)

## Syntax

```luau
saveplace(Options: any?): ()
```

## Example

```luau
if SaveInstanceOptions then
    local Options = SaveInstanceOptions.new()

    Options.FilePath = "saved-place"
    Options.DecompileScripts = false
    saveplace(Options)
else
    saveplace({
        FileName = "saved-place",
        Decompile = false
    })
end

print("done") -- done
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Options` | `any?` | The options of `saveinstance`. There is no root argument |

## Returns

Nothing. Look for the file with `isfile` or `listfiles`.

## Behavior

- The file is binary (`.rbxl`) or XML (`.rbxlx`). The executor adds the extension if the name has none.
- Each service is a root of the file: `Workspace`, `Lighting`, `ReplicatedStorage` and the others.
- The file shows the place as the client sees it. Server scripts and `ServerStorage` are never on the client, so they are missing.
- A large game needs much time, and longer with decompilation.

## Errors

| When | What happens |
| --- | --- |
| The options have the wrong type | An error in executors that accept only `SaveInstanceOptions` |

## How to build it

Call the code of `saveinstance` with the children of the `DataModel` as the roots. The file format has no entry for the `DataModel` itself.

> [!WARNING]
> Do not keep the game thread busy for the whole save. Walk the tree in parts and let frames run between them, or the client looks frozen and Windows offers to close it.

> [!NOTE]
> This check is off by default, because a full save is the heaviest call of all. Set `Crash = true` in `shared.finalUNC` to run it. It then runs only in places with 20,000 instances or less.

- Leave out players and characters, unless the options ask for them.
- The options are argument 1. An executor that shares the C function with `saveinstance` easily reads argument 2 by mistake.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"saveplace"}}
```

**Core checks (2)**

<details>
<summary>writes a Roblox file</summary>

**Expected:** after the call there is a new file that starts with the header of a Roblox place

**How to fix:** Do the same as saveinstance with game as the root, and write the file under the name from FilePath or FileName

</details>
<details>
<summary>saves the services</summary>

**Expected:** the file contains Workspace, Lighting, ReplicatedStorage, StarterGui and StarterPlayer

**How to fix:** Write each service of the DataModel as a root of the file. Do not write the DataModel itself, and do not save only Workspace

</details>

**Edge cases (2)**

<details>
<summary>saves the live place</summary>

**Expected:** a Folder that a script made in ReplicatedStorage is in the file

**How to fix:** Read the tree of the running game at the time of the call. Do not download the place, because objects of the client are not in that file

</details>
<details>
<summary>uses the name from the options</summary>

**Expected:** the name of the new file starts with the name from FilePath or FileName

**How to fix:** Read the options from argument 1, because saveplace has no root argument. You can add .rbxl or .rbxlx, but do not replace the name

</details>
<!-- checks:end -->

## See also

- [`saveinstance`](saveinstance.md): saves one part of the game
- [`SaveInstanceOptions.new`](SaveInstanceOptions.new.md): makes the options
- [`decompile`](decompile.md): gives the source of scripts
