# Fallback names do the same work

Old scripts know a function under an old name, and new scripts try several names in a row. Each name that the executor has must do the work of the main name.

**Extended** | Compatibility | no global function

## Syntax

```luau
local Request = (syn and syn.request) or (http and http.request) or http_request or request
```

## Parameters

This entry tests how functions work together, so it has no parameters of its own.

## Returns

The first name that exists. A script never tests if this function works, so a broken old name is worse than a missing one.

## Behavior

| Function | Names that scripts try |
| --- | --- |
| Web request | `request`, `http_request`, `http.request`, `httprequest`, `fluxus.request` |
| Hidden interface | `gethui`, `get_hidden_gui`, `get_hui` |
| Set the identity | `setthreadidentity`, `setidentity`, `setthreadcontext`, `set_thread_identity`, `syn_context_set` |
| Read the identity | `getthreadidentity`, `getidentity`, `getthreadcontext`, `get_thread_identity` |
| Clipboard | `setclipboard`, `toclipboard`, `set_clipboard`, `Clipboard.set` |
| Garbage collector | `getgc`, `get_gc_objects` |
| Constants | `debug.getconstants`, `getconstants`, `getconsts` |
| Upvalues | `debug.getupvalues`, `getupvalues`, `getupvals` |
| Luau function | `islclosure`, `is_l_closure`, `is_lclosure` |
| Connections | `getconnections`, `get_signal_cons`, `get_connections` |
| Custom asset | `getcustomasset`, `getsynasset` |
| Second reference | `cloneref`, `clonereference` |
| Copy of a function | `clonefunction`, `copyfunction`, `clonefunc` |
| Instances without a parent | `getnilinstances`, `get_nil_instances` |

- No name in this table is required here. A missing function costs points only on its own page.
- If two names hold the same function, the check passes at once. If not, finalUNC does one small task with each name.
- A name that sets the identity must also change the rights of the thread, not only the number.
- If the main name does not work, the check is skipped, because its own page reports it. All checks are skipped for an executor that has neither the rights of a Roblox script nor real files.
- The clipboard check saves your text first and puts it back.
- The names for `queueonteleport` are not compared, because a call would run code after the next teleport.

## Errors

A name that raises an error for a normal call fails its check.

## Example

```luau
local Request = (syn and syn.request) or (http and http.request) or http_request or request
local Reply = Request({
    Url = "https://httpbin.org/get",
    Method = "GET"
})

print(Reply.StatusCode) --> 200
```

## Notes for executor developers

1. Make each closure once.
2. Store the same closure under all its names, in the globals and in the libraries.
3. Remove a name that you do not want to support. Scripts then take the next one.

> [!TIP]
> Keep one table with the main name and its other names, and fill the globals from it in a loop. Then an update of a function reaches each name.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| each name for web requests works | Core | each name that the executor has for web requests does the same work as the main name | Register one request function under each name. A script takes the first name that exists and never tries the next one |
| each name for the hidden interface works | Core | each name that the executor has for the hidden interface does the same work as the main name | Let each name return the container of gethui. A name that returns nil makes the window of the script invisible |
| each name for setting the identity works | Core | each name that the executor has for setting the identity does the same work as the main name | Register setthreadidentity under each name. An old name that does nothing leaves the script without the rights that it asked for |
| each name for reading the identity works | Strict | each name that the executor has for reading the identity does the same work as the main name | Register getthreadidentity under each name. A script that reads a wrong number restores a wrong identity later |
| each name for the clipboard works | Strict | each name that the executor has for the clipboard does the same work as the main name | Register setclipboard under each name, so the text goes to the clipboard of Windows each time |
| each name for the garbage collector list works | Strict | each name that the executor has for the garbage collector list does the same work as the main name | Register getgc under each name, with the same default for the argument that includes tables |
| each name for the constants of a function works | Strict | each name that the executor has for the constants of a function does the same work as the main name | Put the same closure in the debug library and in the globals. Do not keep an older version for one of them |
| each name for the upvalues of a function works | Strict | each name that the executor has for the upvalues of a function does the same work as the main name | Put the same closure in the debug library and in the globals, so both read the upvalues of a Luau function in the same order |
| each name for the check for a Luau function works | Strict | each name that the executor has for the check for a Luau function does the same work as the main name | Register islclosure under each name. Check that you did not register iscclosure by mistake, because it gives the opposite result |
| each name for the connections of a signal works | Strict | each name that the executor has for the connections of a signal does the same work as the main name | Register getconnections under each name, so scripts get the same connection objects from each of them |
| each name for custom assets works | Strict | each name that the executor has for custom assets does the same work as the main name | Register getcustomasset also as getsynasset. Both take a path in the workspace and return a content link |
| each name for a second reference to an Instance works | Strict | each name that the executor has for a second reference to an Instance does the same work as the main name | Register cloneref under each name. Do not return the argument itself, because scripts use the new reference to stay out of the instance cache |
| each name for a copy of a function works | Strict | each name that the executor has for a copy of a function does the same work as the main name | Register clonefunction under each name. A name that returns the original function gives the script no protection from later hooks |
| each name for Instances without a parent works | Strict | each name that the executor has for Instances without a parent does the same work as the main name | Register getnilinstances under each name, so each call makes a new list of the Instances that exist now |
<!-- checks:end -->

## See also

- [The syn table is complete](The-syn-table-is-complete.md): the names of Synapse X
- [request](../Network/request.md): sends a web request
- [setthreadidentity](../Reflection/setthreadidentity.md): changes the identity
