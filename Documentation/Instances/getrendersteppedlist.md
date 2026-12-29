# getrendersteppedlist

Lists the functions that scripts bound with `RunService:BindToRenderStep`. Roblox itself has no way to read them.

**Extended** | Instances | Aliases: `get_render_stepped_list`, `get_renderstepped_list`

## Syntax

```luau
getrendersteppedlist(): {{Name: string, Priority: number, Function: ((number) -> ())?, Thread: thread?}}
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `List` | `{Binding}` | A new array with one table for each binding |

| Field | Type | Description |
| --- | --- | --- |
| `Name` | `string` | The name that the script gave to the binding |
| `Priority` | `number` | The priority of the binding |
| `Function` | `function?` | The bound function. Nil if it belongs to another Luau state |
| `Thread` | `thread?` | The thread that made the binding, if the executor knows it |

## Behavior

- `Function` is the function that was bound. `==` is true.
- After `UnbindFromRenderStep`, the entry is not in the next list.
- Bindings from before your executor started are in the list.
- A connection from `RunService.RenderStepped:Connect` is not a binding. Use [getconnections](../Signals/getconnections.md) for it.
- The order is not defined.

## Errors

None.

## Example

```luau
local RunService = game:GetService("RunService")

local function Update(DeltaTime)
end

RunService:BindToRenderStep("MyUpdate", 321, Update)

for _, Binding in getrendersteppedlist() do
    if Binding.Function == Update then
        print(Binding.Name, Binding.Priority) --> MyUpdate 321
    end
end

RunService:UnbindFromRenderStep("MyUpdate")
```

## Notes for executor developers

1. Find the map of bindings in `RunService`. It goes from a priority to a list of items with a name and a function reference.
2. Walk it on each call and make one table for each item.
3. Compare the Luau state of the reference with yours. If it is the same, push the function with `lua_getref`. If not, leave `Function` out.

Common mistakes:

- The connections of `RenderStepped` come back.
- A hook of `BindToRenderStep` fills a private list. Older bindings are missing, and entries stay after the unbind.
- `Priority` is an `EnumItem` or a constant. Push the number from the map.

## What finalUNC checks

A function that nobody bound must not be in the list, so a list of all functions in memory fails.

In the finalUNC lobby, a game script has a binding from before your executor started. The list must have it too.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| finds a new binding | Core | the list has an entry whose Function is the function that was bound, and no entry for a function that nobody bound | Read the map of render step bindings in RunService and push the stored function with lua_getref. The connections of RenderStepped are a different list, and so are the functions of the garbage collector |
| entry has the name and the priority | Strict | Name is the name of the binding, and Priority is its number, for two bindings | Push the name string and the priority of each binding. The priority is a number and not an EnumItem |
| finds the binding of a game script | Core | in the lobby, the list has TestbedRender with the function Render of the script Input | Read the bindings of the engine. A hook on BindToRenderStep misses each binding from before your executor started |
| entry goes away after the unbind | Strict | the entry is not in a new list after UnbindFromRenderStep | Read the engine map on each call. Do not hook BindToRenderStep to fill a list of your own |
| leaves out connections of RenderStepped | Strict | a function from RenderStepped:Connect is not in the list, although a bound function is | Do not return getconnections(RunService.RenderStepped). List only the bindings of BindToRenderStep |
| Thread is a thread or nil | Strict | the field Thread of the entry is a thread, or it is not there | Push the thread that owns the binding with lua_pushthread, or leave the field out. Do not push a number or a light userdata |
<!-- checks:end -->

## See also

- [getconnections](../Signals/getconnections.md): the connections of an event
