# game.GetObjects

Loads a model from a content ID and returns its instances in a table. Interface libraries load their windows with it, in the form `game:GetObjects(Id)[1]`.

**Extended** | Scripts | Aliases: `getobjects`, `GetObjects`, `getobjectsasync`, `get_objects`

## Syntax

```luau
game:GetObjects(Asset: string): {Instance}
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Asset` | `string` | A content ID such as `rbxassetid://1028606`, or the result of `getcustomasset` |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Objects` | `{Instance}` | The roots of the model. Entry 1 is ready when the call returns |

## Behavior

- The call waits until the model is loaded.
- The instances have no parent. The script decides where they go.
- Each call makes new instances.
- Many executors return only the first root of a model with several roots, so do not depend on more than entry 1.
- Some executors also have the global `getobjects(Asset)`. Potassium also accepts `getobjects(game, Asset)` there.
- Roblox has a method with this name too, but it needs the rights of a plugin.

## Errors

| When | What happens |
| --- | --- |
| The asset does not exist or cannot be loaded | An error. Madium documents an empty table |

## Example

```luau
writefile("example-model.rbxmx", [[
<roblox version="4">
    <Item class="Folder" referent="A">
        <Properties><string name="Name">Loaded</string></Properties>
    </Item>
</roblox>]])

local Model = game:GetObjects(getcustomasset("example-model.rbxmx"))[1]

print(Model.Name, Model.ClassName, Model.Parent) -- Loaded Folder nil
delfile("example-model.rbxmx")
```

finalUNC writes a small model file and loads it through `getcustomasset`. If the executor loads only assets from the web, the main checks use a public hat of Roblox instead, and the exact checks are skipped.

## Notes for executor developers

There are two designs:

- Run the method of the engine with the identity of a plugin or higher, and restore the identity after it.
- Call the loader of the engine for local content, such as `InsertService:LoadLocalAsset`, and put the result into a table.

> [!WARNING]
> Answer the name in `__namecall` and in `__index` of `game`. A global `getobjects` alone does not help the scripts that use the method.

- Return a table, also for one instance. `[1]` on an instance raises an error.
- Do not parent the result. A `LocalScript` in the model would start at once.
- Do not give the same instances again from a cache. One script destroys its copy, and the next script gets a dead one.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| loads a model into a table | Core | entry 1 of the table is the root of the model when the call returns, and each entry is an Instance | Load the asset with the identity of a plugin or higher, and wait until it is complete. Return a table, not the Instance itself. Scripts read [1] directly after the call |
| the root has no parent | Core | Parent of the first entry is nil | Give the loaded instances to the script and do not put them into the game. The script decides where they go, and its LocalScripts must not start before that |
| loads children and their properties | Strict | a Folder with one StringValue comes back with the StringValue and its text | Load the complete file. If you read the file yourself, apply the properties of each Item and set the parents after all instances exist |
| makes new instances for each call | Strict | two calls with the same address give two different roots with the same name | Build the instances again in each call, or clone them. If you keep the first result in a cache, a script that destroys its copy breaks the next script |
| works as a method of game | Strict | game:GetObjects(Asset) gives the table, not only a global function | Answer the name GetObjects in __index and in __namecall of game, or let the method of the engine run with the identity of a plugin. Most interface libraries use this form |
| getobjects gives the same model | Strict | if the global getobjects exists, getobjects(Asset) loads the same model as the method | The global has no self argument, so the address is argument 1. Accept game as an extra first argument for old scripts |
<!-- checks:end -->

## See also

- [`getcustomasset`](../Filesystem/getcustomasset.md): makes a content ID for a model file
- [`saveinstance`](saveinstance.md): writes such a model file
- [`game.HttpGet`](../Network/game.HttpGet.md): loads text from the web
