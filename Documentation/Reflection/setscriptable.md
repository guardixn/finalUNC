# setscriptable

Makes a property available or unavailable to normal indexing. After `setscriptable(Fire, "size_xml", true)`, each script can use `Fire.size_xml` like any other property.

**Standard** | [Reflection](../README.md#reflection)

## Syntax

```luau
setscriptable(Object: Object, Property: string, State: boolean): boolean?
```

## Example

```luau
local Fire = Instance.new("Fire")
local Before = setscriptable(Fire, "size_xml", true)

print(Before) --> false
print(Fire["size_xml"]) --> 5

setscriptable(Fire, "size_xml", false)
print((pcall(function()
    return Fire["size_xml"]
end))) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | Object | An Instance of the class that has the property, or another Object such as an `EditableImage`. |
| `Property` | string | The exact name of the property. |
| `State` | boolean | `true` makes the property scriptable. `false` makes it not scriptable. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Before` | boolean? | Whether the property was scriptable before the call. `nil` is allowed, and some executors return nothing. |

## Behavior

- After `true`, you can read and assign the property. After `false`, an index raises an error again.
- The flag usually belongs to the class, so other Instances change too. In Lynx it belongs to the one Instance.
- `false` also works for a property that is normally scriptable. In Lynx only `isscriptable` shows this, and the index keeps working.
- Some hidden properties never work, because their type has no Luau value.

> [!WARNING]
> A game can notice that a property became readable. Restore the old state before the next yield. For one read or write, `gethiddenproperty` and `sethiddenproperty` are safer.

## Errors

| When | What happens |
| --- | --- |
| The class has no such property | `false`, `nil` or an error. |

## How to build it

1. Find the property descriptor in the class descriptor of the Instance.
2. Save its scriptable bit, then write the new one.
3. Return the saved bit.

**Common mistakes**

- `true` works, but `false` does nothing. Each property that a script opened stays open for the game.
- An inverted `State`.
- Changing only the answer of `isscriptable`.
- A hook on `__index` for one Instance. A read works, but an assignment fails.
- The new state as the result. The caller needs the old one to restore the property.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"setscriptable"}}
```

**Core checks (2)**

<details>
<summary>true makes a hidden property readable</summary>

**Expected:** after the call, Fire.size\_xml can be indexed and gives the size of the Fire

**How to fix:** Set the scriptable bit in the flags of the property descriptor. A change of the isscriptable result alone does not change the index

</details>
<details>
<summary>false hides it again</summary>

**Expected:** an index of Fire.size\_xml works after true and raises an error after false

**How to fix:** Clear the same bit when State is false. If the property is readable only after false, your State argument is inverted

</details>

**Edge cases (5)**

<details>
<summary>true makes a hidden property writable</summary>

**Expected:** Fire.size\_xml can be assigned, and Fire.Size shows the new value

**How to fix:** Change the descriptor and not only the \_\_index path. A hook on \_\_index for one Instance does not make the assignment work

</details>
<details>
<summary>turns off a normal property</summary>

**Expected:** after false, Smoke.RiseVelocity cannot be indexed or isscriptable gives false for it, and after true it gives 1

**How to fix:** Accept each property that exists, not only the ones that start as NotScriptable. The flag is the same for all of them

</details>
<details>
<summary>accepts an Object that is not an Instance</summary>

**Expected:** IsReplicatedCopy of an EditableImage can be indexed after true and not after false

**How to fix:** Check argument 1 for the Object type too, not only for Instance. An EditableImage has a class descriptor like each Instance, but typeof gives Object

</details>
<details>
<summary>returns the old state</summary>

**Expected:** the first call with true gives false, and the second one gives true. nil is allowed too

**How to fix:** Save the old bit before you write the new one, and return the old bit. The new state as the result tells the caller nothing

</details>
<details>
<summary>a missing property does not give true</summary>

**Expected:** a name that is not a property gives false or nil, or the call raises an error

**How to fix:** Test the result of the descriptor lookup before you use it. A missing property has no old state, so true is wrong

</details>
<!-- checks:end -->

## See also

- [`isscriptable`](isscriptable.md): reads the flag
- [`gethiddenproperty`](gethiddenproperty.md): reads a value without this change
- [`sethiddenproperty`](sethiddenproperty.md): writes a value without this change
- sUNC: <https://docs.sunc.su/Reflection/setscriptable/>
