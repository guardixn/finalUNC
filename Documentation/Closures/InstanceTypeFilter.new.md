# InstanceTypeFilter.new

Makes a call filter that matches when one argument is an Instance of a given class. Use it to hook a method for one kind of object, such as `FireServer` of a `RemoteEvent`.

**Optional** | [Closures](../README.md#closures)

## Syntax

```luau
InstanceTypeFilter.new(Index: number, ClassName: string): InstanceTypeFilter
```

## Example

```luau
local Kind = getfilter(InstanceTypeFilter.new(1, "BasePart"), function()
    return "not a part"
end, function(Part)
    return `a part with the class {Part.ClassName}`
end)

print(Kind(Instance.new("Part"))) --> a part with the class Part
print(Kind(Instance.new("Folder"))) --> not a part
print(Kind("Part")) --> not a part
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Index` | `number` | Which argument to look at. The first argument is 1. In a `__namecall` hook the object is argument 1. |
| `ClassName` | `string` | The name of a class. It can be an abstract class such as `"BasePart"`. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Filter` | `InstanceTypeFilter` | A filter object for `hookfunction`, `hookmetamethod`, `oth.hook` or `getfilter` |

## Behavior

- The filter works like `Instance:IsA()`. `"BasePart"` matches a `Part`, a `MeshPart` and each other subclass.
- Values that are not an Instance never match and never raise an error.
- Athena refuses a class name that does not exist. Lynx does not say what happens, so check the spelling.

The filter object has these properties:

| Property | Type | Description |
| --- | --- | --- |
| `ArgumentIndex` | `number` | The index |
| `InstanceType` | `string` | The name of the class |

## Errors

| When | What happens |
| --- | --- |
| `Index` is below 1 or not a whole number | An error |
| `ClassName` does not exist | An error on Athena |

## How to build it

Look the class descriptor up when you make the filter. For the check, read the descriptor of the Instance and walk up its base classes until you find the same pointer.

- First check that the value is a userdata with the tag of an Instance. A `CFrame` is a userdata too, and its memory has no class descriptor.
- Do not call `IsA` from the filter. It is a namecall, so it replaces `L->namecall` and enters a `__namecall` hook again.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"InstanceTypeFilter.new"}}
```

**Core checks (1)**

<details>
<summary>matches the class and its subclasses</summary>

**Expected:** with "BasePart", a Part goes to the hook, and a Folder goes to the original

**How to fix:** Walk the class descriptor of the Instance up to its root, as IsA does. A comparison with ClassName misses the subclasses

</details>

**Edge cases (5)**

<details>
<summary>reads the argument at the index</summary>

**Expected:** with index 2, only the second argument counts

**How to fix:** Index 1 is the first argument. In a hook of \_\_namecall this is the object, and the first real argument has the index 2

</details>
<details>
<summary>never matches other values</summary>

**Expected:** nil, the string "Folder", a table with a ClassName and a CFrame go to the original without an error

**How to fix:** Check that the value is a userdata with the tag and the metatable of an Instance before you read a class from it

</details>
<details>
<summary>an unknown class never matches</summary>

**Expected:** a class name that does not exist raises an error, or the filter matches no Instance

**How to fix:** Look the name up in the class table of the engine when you make the filter. An error at once shows a typing mistake

</details>
<details>
<summary>shows its settings</summary>

**Expected:** ArgumentIndex and InstanceType give the values of the filter

**How to fix:** Answer these names in \_\_index of the filter object

</details>
<details>
<summary>refuses the index 0</summary>

**Expected:** an index below 1 raises an error

**How to fix:** Check that the index is a whole number above 0 when you make the filter

</details>
<!-- checks:end -->

## See also

- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`UserdataTypeFilter.new`](UserdataTypeFilter.new.md): makes a call filter that matches when one argument is a userdata of the same kind as an example
- [`NamecallFilter.new`](NamecallFilter.new.md): makes a call filter that matches when a method with a given name is called
- [`hookmetamethod`](hookmetamethod.md): replaces a metamethod of an object, and returns a function that still runs the original metamethod
