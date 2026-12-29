# cleardrawcache

Destroys every object that `Drawing.new` made. Scripts call it when they unload and have no list of their own objects.

**Standard** | Drawing | Aliases: `Drawing.clear`, `Drawing.Clear`, `clear_draw_cache`, `cleardrawingcache`, `clear_drawing_cache`

## Syntax

```luau
cleardrawcache(): ()
```

## Parameters

None.

## Returns

Nothing.

## Behavior

- Hidden and visible objects are destroyed. `__OBJECT_EXISTS` of each one becomes `false`, at the latest one frame later.
- It also destroys the drawings of all other scripts.
- `Drawing.new` works again directly after the call.
- A call with no object does nothing.

## Errors

None.

## Example

```luau
local Line = Drawing.new("Line")

cleardrawcache()
task.wait()
print(Line.__OBJECT_EXISTS) --> false
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| destroys hidden and visible objects | Core | __OBJECT_EXISTS is false within one second for a hidden object of each type and for a visible Line, Square, Circle and Quad | Take the lock of the render thread, mark each state in the list as destroyed, then empty the list. The handles must read this mark, not a flag of their own |
| the shapes leave the screen | Core | you read a number that was drawn after the call. The old shapes at the same place do not cover it | Empty the list that the renderer reads. If only the handles get the destroyed mark, the shapes stay on the screen until the game ends |
| Drawing.new works after it | Core | a Line that is made after the call exists in the next frame and keeps its Thickness | Empty the list but keep the renderer. If you release the renderer or run the clear later, new objects are lost too |
| old handles stay dead | Strict | a cleared Line still has __OBJECT_EXISTS false after 20 new Lines are made | Do not start the object numbers at 0 again after the clear. An old handle with number 0 then controls the first new object |
| a second call does nothing | Strict | cleardrawcache raises no error when there is no object, and returns nothing | Check for an empty list. Set each texture and font pointer to null after you release it, so the second call does not release it again |
| you can see the shapes | Core | you read a number that the seven types of Drawing.new form. No destroyed shape, no hidden shape and no shape with a lower ZIndex covers it | Draw each object of the list in each frame, in the order of ZIndex, and skip it when Visible is false. Destroy must take the object out of this list |
<!-- checks:end -->

## See also

- [Drawing.new](Drawing.new.md): makes new objects
- [DrawingImmediate.GetPaint](DrawingImmediate.GetPaint.md): shapes that end with the frame
