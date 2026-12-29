# The syn table is complete

`syn` is the library table of Synapse X. Many scripts still look for it, and they trust it as soon as it is there. An executor can leave it out, but a table with half of the functions breaks more scripts than no table.

**Optional** | Compatibility | no global function

## Syntax

```luau
syn.request(Options: {[string]: any}): {[string]: any}
syn.protect_gui(Gui: ScreenGui): ()
syn.unprotect_gui(Gui: ScreenGui): ()
syn.set_thread_identity(Identity: number): ()
syn.get_thread_identity(): number
syn.write_clipboard(Text: string): ()
syn.queue_on_teleport(Code: string): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Gui` | `ScreenGui` | The interface to hide from the scripts of the game. Call it before you set `Parent` |

The other functions take the same values as their normal names. The links below lead to them.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `syn` | `table` or `nil` | The library. `nil` is correct for an executor without it |

`syn.protect_gui` and `syn.unprotect_gui` return nothing.

## Behavior

| Member | Same as |
| --- | --- |
| `syn.request` | [request](../Network/request.md) |
| `syn.set_thread_identity`, `syn.get_thread_identity` | [setthreadidentity](../Reflection/setthreadidentity.md), [getthreadidentity](../Reflection/getthreadidentity.md) |
| `syn.write_clipboard` | [setclipboard](../Miscellaneous/setclipboard.md) |
| `syn.queue_on_teleport` | [queueonteleport](../Miscellaneous/queueonteleport.md) |
| `syn.crypt`, second name `syn.crypto` | The crypt library |
| `syn.websocket.connect` | [WebSocket.connect](../Network/WebSocket.connect.md) |
| `syn.oth` | The hook library of Synapse V3. Needed only if the version text starts with `v3` |

- `syn.write_clipboard` is optional. Synapse V3 has only `setclipboard`, and scripts look for both names.
- Any other part of `syn` is required only if the executor has the same function under another name. A function that is missing everywhere costs points only on its own page.
- Without a `syn` table, all checks are skipped.
- finalUNC does not test whether `protect_gui` hides the interface. Synapse X and Synapse V3 document two different ways.

## Errors

`syn.unprotect_gui` raises an error in Synapse X if the ScreenGui is not protected. finalUNC does not require it.

## Example

```luau
local Window = Instance.new("ScreenGui")

if syn and syn.protect_gui then
    syn.protect_gui(Window)
end

Window.Parent = game:GetService("CoreGui")
print(Window.Parent) --> CoreGui
```

## Notes for executor developers

1. Decide first: a complete table, or no table.
2. Register your existing closures in it. Do not write a second version of a function.
3. Let `protect_gui` mark the ScreenGui and return no value.

> [!WARNING]
> Some scripts use the result of `syn.protect_gui` as the `Parent` of their window. A result of `true` stops them with an error.

Common mistakes:

- A `syn` table with only `request`, made for one script. Other scripts then read `syn.crypt.hash` and stop.
- A version text such as `v3.2` together with a `syn` table without `syn.oth`. A known remote spy takes this for Synapse V3.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| syn has the functions that hubs call | Core | syn has protect_gui and unprotect_gui, and a syn name for each function that the executor has under another name | Put your existing functions in syn under the names of Synapse X, or remove the table. A script that finds syn uses it and does not look for the normal name again |
| a protected window still works | Core | syn.protect_gui returns nothing, and the ScreenGui keeps its children and can go into CoreGui after it | Mark the ScreenGui and return no value. Scripts call syn.protect_gui before they set Parent, and some use its result as the Parent, so a result of true raises an error there |
| a window works after unprotect_gui | Strict | syn.unprotect_gui accepts a protected ScreenGui, and the ScreenGui can get a new Parent after it | Remove only the mark that syn.protect_gui made. Do not destroy the ScreenGui and do not lock its Parent |
| syn has its crypt and websocket libraries | Strict | syn.crypt and syn.websocket have a function for each part of crypt and WebSocket that the executor has | Point syn.crypt and syn.websocket to your existing functions. Scripts read syn.crypt.hash without a check for syn.crypt, so a missing table stops them with an error |
| syn.request works like request | Strict | syn.request sends the request and returns StatusCode and Body, as request does | Register the same closure as syn.request and as request. Do not keep an older version for the syn table |
| the syn identity functions use the same identity | Strict | syn.set_thread_identity changes the number that getthreadidentity returns, and syn.get_thread_identity returns that number | Register the closures of setthreadidentity and getthreadidentity in syn. Two stores for one identity give scripts wrong rights |
| syn.crypto is the same library as syn.crypt | Strict | syn.crypto does not exist, or it has the functions of syn.crypt | Set syn.crypto = syn.crypt. Synapse X documents it as a second name and not as a library of its own |
| a version 3 has the hook library in syn | Strict | syn.oth.hook and syn.oth.unhook exist if the version from identifyexecutor starts with v3 | Add syn.oth with hook and unhook, or start the version text with something else than v3. Scripts take syn with a version v3 for Synapse V3 and use syn.oth without a check |
<!-- checks:end -->

## See also

- [Fallback names do the same work](Fallback-names-do-the-same-work.md): other names of the same functions
- [gethui](../Instances/gethui.md): the modern way to hide an interface
