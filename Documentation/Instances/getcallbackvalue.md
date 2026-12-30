# getcallbackvalue

Returns the function that a script assigned to a callback property, such as `BindableFunction.OnInvoke` or `RemoteFunction.OnClientInvoke`. Luau can write these properties, but a normal read raises an error.

**Standard** | [Instances](../README.md#instances) | Also named `getcallbackmember`, `get_callback_value`, `get_callback_member`

## Syntax

```luau
getcallbackvalue(Object: Instance, Property: string): any?
```

## Example

```luau
local Bindable = Instance.new("BindableFunction")

print(getcallbackvalue(Bindable, "OnInvoke")) --> nil

Bindable.OnInvoke = function(Name)
    return `Hello {Name}`
end

local Callback = getcallbackvalue(Bindable, "OnInvoke")

print(Callback("World")) --> Hello World
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | `Instance` | The object that has the callback property |
| `Property` | `string` | The name of the callback property |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Callback` | `any?` | The assigned function, or nil if there is none |

## Behavior

- The result is the same function that was assigned. `==` is true.
- It works for callbacks of game scripts too. This is its main use.
- The call does not run the function and does not change the property.
- Each call reads the current value.
- For a name that is not a callback, some executors raise an error and others return nil.
- `RemoteFunction.OnServerInvoke` has its value on the client too, although only the server calls it.
- A callback of another Luau state, for example of a script in an Actor, gives nil.
- Volt has a third argument that also returns values that are not functions.

## Errors

| When | What happens |
| --- | --- |
| `Object` is not an Instance | An error |
| `Property` is missing | An error |
| `Property` does not exist | An error or nil |

## How to build it

1. Find the property in the class descriptor of the object. A callback has its own descriptor type, which holds the place of the function in the object.
2. Read the reference there. If it is empty, push nil.
3. Compare the `global_State` of the reference with the one of the caller. Push nil if it is another one.
4. Push the function with `lua_getref`.

Common mistakes:

- A new closure that calls the original comes back. `==` is false, and a hook on it has no effect on the game.
- The reference is released after the read, so the next `Invoke` of the game fails.
- One fixed offset is used. `OnInvoke` and `OnClientInvoke` are at different places.
- Only Luau functions pass. A callback can also be a C function.

> [!WARNING]
> A function of another Luau state on your stack breaks the garbage collector, and the client crashes later. Real had this bug and fixed it.

## What finalUNC checks

Eight objects get their callbacks in a random order, and each one must give its own function.

In the finalUNC lobby, the callback of a game script writes a secret into a table, and only the server knows if the secret is right. So the result must be the real function. The check with a callback from an Actor runs only with `Crash = true`.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getcallbackvalue"}}
```

**Core checks (5)**

<details>
<summary>returns the function of OnInvoke</summary>

**Expected:** the result is the same function (==) that was assigned to BindableFunction.OnInvoke

**How to fix:** Find the callback descriptor of the class, read the function ref that it stores in the object, and push it with lua\_getref. Do not make a wrapper

</details>
<details>
<summary>returns nil when nothing is assigned</summary>

**Expected:** nil and no error for a new BindableFunction, although another one has a callback

**How to fix:** If the stored ref is empty, call lua\_pushnil and return 1. Do not raise an error, and do not search other objects

</details>
<details>
<summary>returns the function of OnClientInvoke</summary>

**Expected:** nil before the assignment, and the same function after it, for RemoteFunction.OnClientInvoke

**How to fix:** Get the member offset from the callback descriptor of the class. A fixed offset for OnInvoke does not work for RemoteFunction

</details>
<details>
<summary>reads the callback of a game script</summary>

**Expected:** in the lobby, the function that the script Vault gave to OnInvoke. It writes a secret into a table, and the server knows the secret. nil for Unset

**How to fix:** Read the function reference in the object, whoever assigned it. Do not hook \_\_newindex to keep a list, because the game assigns callbacks before your executor starts

</details>
<details>
<summary>each object has its own value</summary>

**Expected:** eight BindableFunctions that get their callbacks in a random order each give their own function

**How to fix:** Read the ref from the object that you received. Do not search the garbage collector for a function that fits

</details>

**Edge cases (8)**

<details>
<summary>reads a callback that only the server calls</summary>

**Expected:** RemoteFunction.OnServerInvoke gives nil before the assignment and the same function after it, also on the client

**How to fix:** Read the member from its callback descriptor and do not ask if the client can call it. Roblox stores the function on both sides

</details>
<details>
<summary>follows a new assignment</summary>

**Expected:** the second function after a second assignment, and nil after an assignment of nil

**How to fix:** Read the ref from the object on each call. Do not keep the first result in a table

</details>
<details>
<summary>does not call or remove the callback</summary>

**Expected:** the callback does not run during the read, and Invoke still works after three reads

**How to fix:** Only push the function. Do not call it, and do not release its ref with lua\_unref

</details>
<details>
<summary>callback keeps its rights after a read</summary>

**Expected:** after getcallbackvalue, OnInvoke of this script can still call GetDebugId when a thread with identity 2 calls Invoke

**How to fix:** Do not assign the callback again to read it. The new owner would be another thread, and the engine takes the identity and the capabilities from the owner

</details>
<details>
<summary>gives no function of another Luau state</summary>

**Expected:** nil or an error for a callback that code in an Actor assigned, if that Actor has its own Luau state

**How to fix:** Compare the global\_State of the stored reference with the one of the caller before you call lua\_getref. A function of another state corrupts the garbage collector

</details>
<details>
<summary>returns a C function</summary>

**Expected:** a callback from newcclosure comes back as the same function

**How to fix:** Push the object of the ref without a test of its kind. lua\_isLfunction is false for a C closure

</details>
<details>
<summary>does not read a normal property</summary>

**Expected:** an error or nil for the property Name, which is not a callback

**How to fix:** Accept only a member whose descriptor is a callback. For each other member, raise an error or return nil

</details>
<details>
<summary>rejects wrong arguments</summary>

**Expected:** an error for nil, a table or a string as the object, and for a missing property name

**How to fix:** Check the Instance tag of argument 1 and use luaL\_checkstring for argument 2 before you read memory

</details>
<!-- checks:end -->

## See also

- [getcallbackthread](getcallbackthread.md): the thread that owns the callback
- [getconnections](../Signals/getconnections.md): the functions of an event
