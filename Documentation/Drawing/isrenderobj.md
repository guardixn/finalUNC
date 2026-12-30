# isrenderobj

Tells whether a value is an object from `Drawing.new`. Scripts use it when a list contains Instances and drawings, for example to choose the correct cleanup.

**Standard** | [Drawing](../README.md#drawing) | Also named `is_render_obj`

## Syntax

```luau
isrenderobj(Object: any): boolean
```

## Example

```luau
local Line = Drawing.new("Line")

print(isrenderobj(Line)) --> true
print(isrenderobj(workspace)) --> false
print(isrenderobj({Visible = true})) --> false

Line:Destroy()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | `any` | The value to test |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Result` | `boolean` | `true` for a drawing object |

## Behavior

- All seven drawing types give `true`.
- Each other value gives `false`, also nil, an Instance and a table with the same fields.
- For a destroyed object, executors do not agree. Athena gives `false`. Lynx and Real give `true`, because they look only at the kind of the value. Read `__OBJECT_EXISTS` to know if the object is alive.

## How to build it

1. Get the pointer with `lua_touserdata`. Return `false` if it is NULL.
2. Compare the userdata tag, or the metatable, with the one that `Drawing.new` sets.
3. Push the answer with `lua_pushboolean`.

Common mistakes:

- `luaL_checkudata` raises an error for each other type. This function must accept everything.
- A test for the type `userdata` alone also accepts Instances and `newproxy`.
- A comparison with the text in `__type` accepts a fake, because each script can write that text.

> [!NOTE]
> A script cannot see a drawing. So these checks count only with `Prompt = true`, after you read a number on the screen, see [Drawing.new](Drawing.new.md).

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"isrenderobj"}}
```

**Core checks (3)**

<details>
<summary>true for each drawing type</summary>

**Expected:** a Line, Text, Image, Circle, Square, Quad and Triangle each give true

**How to fix:** Compare the metatable or the userdata tag with the one that Drawing.new sets, and register it for all seven classes

</details>
<details>
<summary>false for common other values</summary>

**Expected:** a table, an Instance, text, a number and nil give false and raise no error

**How to fix:** Use lua\_touserdata and compare the metatable. luaL\_checkudata raises an error, and a test for type userdata alone accepts each Instance

</details>
<details>
<summary>you can see the shapes</summary>

**Expected:** you read a number that the seven types of Drawing.new form. No destroyed shape, no hidden shape and no shape with a lower ZIndex covers it

**How to fix:** Draw each object of the list in each frame, in the order of ZIndex, and skip it when Visible is false. Destroy must take the object out of this list

</details>

**Edge cases (4)**

<details>
<summary>false for each other kind of value</summary>

**Expected:** a boolean, function, thread, buffer, Vector2, Color3, EnumItem and an empty proxy give false

**How to fix:** Return false for each value that is not your own object. The parameter accepts any type, so no type may raise an error

</details>
<details>
<summary>false for a table that looks like a drawing</summary>

**Expected:** a table with \_\_OBJECT\_EXISTS, Visible, Destroy and the \_\_type Drawing gives false

**How to fix:** Do not look at field names. Compare the identity of the metatable, or keep a weak table of the objects that Drawing.new made

</details>
<details>
<summary>false for a proxy that looks like a drawing</summary>

**Expected:** a proxy from newproxy with the \_\_type Drawing and matching fields gives false

**How to fix:** Do not compare the text of \_\_type, because any script can write it. Compare the metatable pointer or a userdata tag of your own

</details>
<details>
<summary>gives a boolean for a destroyed object</summary>

**Expected:** the result for a destroyed Line is true or false, and there is no error. Executors do not agree which one is correct

**How to fix:** Compare only the metatable or the tag of the userdata. Do not follow the pointer to a state that Destroy released

</details>
<!-- checks:end -->

## See also

- [Drawing.new](Drawing.new.md): makes the objects
- [getrenderproperty](getrenderproperty.md): reads one property of an object
