# isprotohooked

Tells whether `hookproto` replaced the code of a nested function. Check it before a second `hookproto`, because some executors refuse to hook a proto twice.

**Optional** | Closures | Also named `is_proto_hooked`

## Syntax

```luau
isprotohooked(Proto: ProtoProxy | (...any) -> ...any): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Proto` | `ProtoProxy` or `(...any) -> ...any` | The handle from `debug.getproto` or `debug.getprotos` |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsHooked` | `boolean` | `true` while a hook from `hookproto` is active, otherwise `false` |

## Behavior

- The result is `false` before `hookproto`, `true` after it, and `false` again after `restoreproto`.
- The state belongs to the nested function and not to the handle. A second handle for the same function gives the same answer.
- Another nested function of the same outer function has its own state.

## Errors

| When | What happens |
| --- | --- |
| `Proto` is not a proto | An error on most executors. `false` is also accepted. |

## Example

```luau
local function Outer()
    return function()
        return "original"
    end
end

local Proto = debug.getproto(Outer, 1)

print(isprotohooked(Proto)) --> false

hookproto(Proto, function()
    return "hooked"
end)

print(isprotohooked(Proto)) --> true

restoreproto(Proto)
print(isprotohooked(Proto)) --> false
```

## Notes for executor developers

Keep a map from `Proto*` to the saved fields. `hookproto` adds an entry, `restoreproto` removes it, and this function only looks for it.

- **Use the proto pointer as the key.** `debug.getproto` can make a new handle or a new closure for each call. A map by handle loses the state.
- **Do not compare code pointers.** Your own `debug` functions can change constants or code without a hook.
- **Remove the entry when the proto is freed.** Luau can use the same address for a new proto.

The checks also use a function of the game: one of the finalUNC lobby, or the default script `FlagUtil` of Roblox. They need a `debug.getproto` that can read it.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| is false without a hook | Core | exactly false for a nested function that nobody hooked | Push a boolean with lua_pushboolean. Look the proto up in your hook list and return false if it is not there |
| is true while the hook is active | Core | exactly true after hookproto | Let hookproto write to the list that isprotohooked reads |
| knows a hook in a function of the game | Core | exactly false before hookproto and exactly true after it, for a nested function of a game script | Use the Proto pointer behind the handle as the key. Do not keep a list of the functions that you compiled |
| is false after the restore | Core | exactly false after restoreproto | Let restoreproto remove the entry of the proto from the hook list |
| tells two nested functions apart | Core | false for the second nested function while the first is hooked | Use the Proto pointer of the nested function as the key, not the outer function |
| knows the hook from a new handle | Strict | a second result of debug.getproto for the same nested function also gives true | Each debug.getproto call can make a new handle. Keep the state by the Proto pointer and not by the handle |
| is never true for another type | Strict | a number gives an error or false | Check the type of the argument first. Raise an argument error if it is not a proto |
<!-- checks:end -->

## See also

- [`hookproto`](hookproto.md): replaces the code of a nested Luau function, for every closure that is made from it
- [`restoreproto`](restoreproto.md): puts back the original code of a nested function that hookproto changed
- [`debug.getproto`](../Debug/debug.getproto.md): returns a function that is defined inside another function
