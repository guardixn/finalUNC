# isrenderobj

Tells whether a value is an object from `Drawing.new`. Scripts use it when a list contains Instances and drawings, for example to choose the correct cleanup.

**Standard** | Drawing | Alias: `is_render_obj`

## Syntax

```luau
isrenderobj(Object: any): boolean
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

## Errors

None, for any value.

## Example

```luau
local Line = Drawing.new("Line")

print(isrenderobj(Line)) --> true
print(isrenderobj(workspace)) --> false
print(isrenderobj({Visible = true})) --> false

Line:Destroy()
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| true for each drawing type | Core | a Line, Text, Image, Circle, Square, Quad and Triangle each give true | Compare the metatable or the userdata tag with the one that Drawing.new sets, and register it for all seven classes |
| false for common other values | Core | a table, an Instance, text, a number and nil give false and raise no error | Use lua_touserdata and compare the metatable. luaL_checkudata raises an error, and a test for type userdata alone accepts each Instance |
| false for each other kind of value | Strict | a boolean, function, thread, buffer, Vector2, Color3, EnumItem and an empty proxy give false | Return false for each value that is not your own object. The parameter accepts any type, so no type may raise an error |
| false for a table that looks like a drawing | Strict | a table with __OBJECT_EXISTS, Visible, Destroy and the __type Drawing gives false | Do not look at field names. Compare the identity of the metatable, or keep a weak table of the objects that Drawing.new made |
| false for a proxy that looks like a drawing | Strict | a proxy from newproxy with the __type Drawing and matching fields gives false | Do not compare the text of __type, because any script can write it. Compare the metatable pointer or a userdata tag of your own |
| gives a boolean for a destroyed object | Strict | the result for a destroyed Line is true or false, and there is no error. Executors do not agree which one is correct | Compare only the metatable or the tag of the userdata. Do not follow the pointer to a state that Destroy released |
| you can see the shapes | Core | you read a number that the seven types of Drawing.new form. No destroyed shape, no hidden shape and no shape with a lower ZIndex covers it | Draw each object of the list in each frame, in the order of ZIndex, and skip it when Visible is false. Destroy must take the object out of this list |
<!-- checks:end -->

## See also

- [Drawing.new](Drawing.new.md): makes the objects
- [getrenderproperty](getrenderproperty.md): reads one property of an object
