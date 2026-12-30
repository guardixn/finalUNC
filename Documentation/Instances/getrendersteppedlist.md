# getrendersteppedlist

Lists the functions that scripts bound with `RunService:BindToRenderStep`. Roblox itself has no way to read them.

**Standard** | [Instances](../README.md#instances) | Also named `get_render_stepped_list`, `get_renderstepped_list`

## Syntax

```luau
getrendersteppedlist(): {{Name: string, Priority: number, Function: ((number) -> ())?, Thread: thread}}
```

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

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `List` | `{Binding}` | A new array with one table for each binding |

| Field | Type | Description |
| --- | --- | --- |
| `Name` | `string` | The name that the script gave to the binding |
| `Priority` | `number` | The priority of the binding |
| `Function` | `function?` | The bound function. Nil if it belongs to another Luau state |
| `Thread` | `thread` | The thread that called `BindToRenderStep` |

## Behavior

- `Function` is the function that was bound. `==` is true.
- After `UnbindFromRenderStep`, the entry is not in the next list.
- Bindings from before your executor started are in the list.
- A connection from `RunService.RenderStepped:Connect` is not a binding. Use [getconnections](../Signals/getconnections.md) for it.
- The order is not defined.

## How to build it

1. Find the map of bindings in `RunService`. It goes from a priority to a list of items with a name and a function reference.
2. Walk it on each call and make one table for each item.
3. Push the thread of the reference with `lua_pushthread` as `Thread`. It is the one that made the binding, not the one that asks for the list.
4. Compare the Luau state of the reference with yours. If it is the same, push the function with `lua_getref`. If not, leave `Function` out.

Common mistakes:

- The connections of `RenderStepped` come back.
- A hook of `BindToRenderStep` fills a private list. Older bindings are missing, and entries stay after the unbind.
- `Priority` is an `EnumItem` or a constant. Push the number from the map.

## What finalUNC checks

A function that nobody bound must not be in the list, so a list of all functions in memory fails.

In the finalUNC lobby, a game script has a binding from before your executor started. The list must have it too.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getrendersteppedlist"}}
```

**Core checks (2)**

<details>
<summary>finds a new binding</summary>

**Expected:** the list has an entry whose Function is the function that was bound, and no entry for a function that nobody bound

**How to fix:** Read the map of render step bindings in RunService and push the stored function with lua\_getref. The connections of RenderStepped are a different list, and so are the functions of the garbage collector

</details>
<details>
<summary>finds the binding of a game script</summary>

**Expected:** in the lobby, the list has TestbedRender with the function Render of the script Input

**How to fix:** Read the bindings of the engine. A hook on BindToRenderStep misses each binding from before your executor started

</details>

**Edge cases (4)**

<details>
<summary>entry has the name and the priority</summary>

**Expected:** Name is the name of the binding, and Priority is its number, for two bindings

**How to fix:** Push the name string and the priority of each binding. The priority is a number and not an EnumItem

</details>
<details>
<summary>entry goes away after the unbind</summary>

**Expected:** the entry is not in a new list after UnbindFromRenderStep

**How to fix:** Read the engine map on each call. Do not hook BindToRenderStep to fill a list of your own

</details>
<details>
<summary>leaves out connections of RenderStepped</summary>

**Expected:** a function from RenderStepped:Connect is not in the list, although a bound function is

**How to fix:** Do not return getconnections(RunService.RenderStepped). List only the bindings of BindToRenderStep

</details>
<details>
<summary>Thread is the thread that made the binding</summary>

**Expected:** two threads bind one function each, and the field Thread of each entry is its thread

**How to fix:** The binding holds a reference to the thread that called BindToRenderStep. Push this lua\_State with lua\_pushthread, not the thread that asks for the list

</details>
<!-- checks:end -->

## See also

- [getconnections](../Signals/getconnections.md): the connections of an event
