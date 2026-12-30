# cleardrawcache

Destroys every object that `Drawing.new` made. Scripts call it when they unload and have no list of their own objects.

**Standard** | [Drawing](../README.md#drawing) | Also named `Drawing.clear`, `Drawing.Clear`, `clear_draw_cache`, `cleardrawingcache`, `clear_drawing_cache`

## Syntax

```luau
cleardrawcache(): ()
```

## Example

```luau
local Line = Drawing.new("Line")

cleardrawcache()
task.wait()
print(Line.__OBJECT_EXISTS) --> false
```

## Behavior

- Hidden and visible objects are destroyed. `__OBJECT_EXISTS` of each one becomes `false`, at the latest one frame later.
- It also destroys the drawings of all other scripts.
- `Drawing.new` works again directly after the call.
- A call with no object does nothing.

## How to build it

1. Take the lock of the shape list.
2. Set the destroyed mark in each state, then release textures and empty the list.
3. Keep the renderer and the font atlas, because new objects need them.

Common mistakes:

- Only the handles get the destroyed mark, and the renderer has a second list. The shapes stay on the screen.
- The list is changed while a loop goes over it, so every second object stays.
- The object numbers start at 0 again. The first new shape then belongs to an old handle.
- A texture is released a second time in the next call. Set the pointer to null after the release.

> [!WARNING]
> finalUNC calls this function, so the drawings of your other scripts disappear during the test. Run those scripts again to get them back. The result counts only with `Prompt = true`: you read a number that is drawn after the call at the place of the old shapes.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"cleardrawcache"}}
```

**Core checks (4)**

<details>
<summary>destroys hidden and visible objects</summary>

**Expected:** \_\_OBJECT\_EXISTS is false within one second for a hidden object of each type and for a visible Line, Square, Circle and Quad

**How to fix:** Take the lock of the render thread, mark each state in the list as destroyed, then empty the list. The handles must read this mark, not a flag of their own

</details>
<details>
<summary>the shapes leave the screen</summary>

**Expected:** you read a number that was drawn after the call. The old shapes at the same place do not cover it

**How to fix:** Empty the list that the renderer reads. If only the handles get the destroyed mark, the shapes stay on the screen until the game ends

</details>
<details>
<summary>Drawing.new works after it</summary>

**Expected:** a Line that is made after the call exists in the next frame and keeps its Thickness

**How to fix:** Empty the list but keep the renderer. If you release the renderer or run the clear later, new objects are lost too

</details>
<details>
<summary>you can see the shapes</summary>

**Expected:** you read a number that the seven types of Drawing.new form. No destroyed shape, no hidden shape and no shape with a lower ZIndex covers it

**How to fix:** Draw each object of the list in each frame, in the order of ZIndex, and skip it when Visible is false. Destroy must take the object out of this list

</details>

**Edge cases (2)**

<details>
<summary>old handles stay dead</summary>

**Expected:** a cleared Line still has \_\_OBJECT\_EXISTS false after 20 new Lines are made

**How to fix:** Do not start the object numbers at 0 again after the clear. An old handle with number 0 then controls the first new object

</details>
<details>
<summary>a second call does nothing</summary>

**Expected:** cleardrawcache raises no error when there is no object, and returns nothing

**How to fix:** Check for an empty list. Set each texture and font pointer to null after you release it, so the second call does not release it again

</details>
<!-- checks:end -->

## See also

- [Drawing.new](Drawing.new.md): makes new objects
- [DrawingImmediate.GetPaint](DrawingImmediate.GetPaint.md): shapes that end with the frame
