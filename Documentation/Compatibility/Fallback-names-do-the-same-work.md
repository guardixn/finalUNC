# Fallback names do the same work

Old scripts know a function under an old name, and new scripts try several names in a row. Each name that the executor has must do the work of the main name.

**Standard** | [Compatibility](../README.md#compatibility) | no global function

## Syntax

```luau
local Request = (syn and syn.request) or (http and http.request) or http_request or request
```

## Example

```luau
local Request = (syn and syn.request) or (http and http.request) or http_request or request
local Reply = Request({
    Url = "https://httpbin.org/get",
    Method = "GET"
})

print(Reply.StatusCode) --> 200
```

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
| Hook | `hookfunction`, `hookfunc`, `replaceclosure`, `detour_function` |
| Executor function | `isexecutorclosure`, `checkclosure`, `isourclosure`, `is_synapse_function` |
| Read a hidden property | `gethiddenproperty`, `get_hidden_property`, `get_hidden_prop` |
| Write a hidden property | `sethiddenproperty`, `set_hidden_property`, `set_hidden_prop` |
| Instances without a parent | `getnilinstances`, `get_nil_instances` |

- No name in this table is required here. [Common other names exist](Common-other-names-exist.md) has the names that must be there.
- If two names hold the same function, the check passes at once. If not, finalUNC does one small task with each name.
- A name that sets the identity must also change the rights of the thread, not only the number.
- If the main name does not work, the check is skipped, because its own page reports it. All checks are skipped for an executor that has neither the rights of a Roblox script nor real files.
- The hook check hooks a new function of finalUNC, never one of the game.
- The clipboard check saves your text first and puts it back.
- The names for `queueonteleport` are not compared, because a call would run code after the next teleport.

## Errors

A name that raises an error for a normal call fails its check.

## How to build it

1. Make each closure once.
2. Store the same closure under all its names, in the globals and in the libraries.
3. Remove a name that you do not want to support. Scripts then take the next one.

> [!TIP]
> Keep one table with the main name and its other names, and fill the globals from it in a loop. Then an update of a function reaches each name.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Fallback names do the same work"}}
```

**Core checks (3)**

<details>
<summary>each name for web requests works</summary>

**Expected:** each name that the executor has for web requests does the same work as the main name

**How to fix:** Register one request function under each name. A script takes the first name that exists and never tries the next one

</details>
<details>
<summary>each name for the hidden interface works</summary>

**Expected:** each name that the executor has for the hidden interface does the same work as the main name

**How to fix:** Let each name return the container of gethui. A name that returns nil makes the window of the script invisible

</details>
<details>
<summary>each name for setting the identity works</summary>

**Expected:** each name that the executor has for setting the identity does the same work as the main name

**How to fix:** Register setthreadidentity under each name. An old name that does nothing leaves the script without the rights that it asked for

</details>

**Edge cases (15)**

<details>
<summary>each name for reading the identity works</summary>

**Expected:** each name that the executor has for reading the identity does the same work as the main name

**How to fix:** Register getthreadidentity under each name. A script that reads a wrong number restores a wrong identity later

</details>
<details>
<summary>each name for the clipboard works</summary>

**Expected:** each name that the executor has for the clipboard does the same work as the main name

**How to fix:** Register setclipboard under each name, so the text goes to the clipboard of Windows each time

</details>
<details>
<summary>each name for the garbage collector list works</summary>

**Expected:** each name that the executor has for the garbage collector list does the same work as the main name

**How to fix:** Register getgc under each name, with the same default for the argument that includes tables

</details>
<details>
<summary>each name for the constants of a function works</summary>

**Expected:** each name that the executor has for the constants of a function does the same work as the main name

**How to fix:** Put the same closure in the debug library and in the globals. Do not keep an older version for one of them

</details>
<details>
<summary>each name for the upvalues of a function works</summary>

**Expected:** each name that the executor has for the upvalues of a function does the same work as the main name

**How to fix:** Put the same closure in the debug library and in the globals, so both read the upvalues of a Luau function in the same order

</details>
<details>
<summary>each name for the check for a Luau function works</summary>

**Expected:** each name that the executor has for the check for a Luau function does the same work as the main name

**How to fix:** Register islclosure under each name. Check that you did not register iscclosure by mistake, because it gives the opposite result

</details>
<details>
<summary>each name for the connections of a signal works</summary>

**Expected:** each name that the executor has for the connections of a signal does the same work as the main name

**How to fix:** Register getconnections under each name, so scripts get the same connection objects from each of them

</details>
<details>
<summary>each name for custom assets works</summary>

**Expected:** each name that the executor has for custom assets does the same work as the main name

**How to fix:** Register getcustomasset also as getsynasset. Both take a path in the workspace and return a content link

</details>
<details>
<summary>each name for a second reference to an Instance works</summary>

**Expected:** each name that the executor has for a second reference to an Instance does the same work as the main name

**How to fix:** Register cloneref under each name. Do not return the argument itself, because scripts use the new reference to stay out of the instance cache

</details>
<details>
<summary>each name for a copy of a function works</summary>

**Expected:** each name that the executor has for a copy of a function does the same work as the main name

**How to fix:** Register clonefunction under each name. A name that returns the original function gives the script no protection from later hooks

</details>
<details>
<summary>each name for hooking a function works</summary>

**Expected:** each name that the executor has for hooking a function does the same work as the main name

**How to fix:** Register hookfunction under each name, and return the original function from each of them. A script that saves the result of an old name calls it for each normal call

</details>
<details>
<summary>each name for the check for an executor function works</summary>

**Expected:** each name that the executor has for the check for an executor function does the same work as the main name

**How to fix:** Register isexecutorclosure under each name. Remote spies use an old name to leave out the calls of their own code

</details>
<details>
<summary>each name for reading a hidden property works</summary>

**Expected:** each name that the executor has for reading a hidden property does the same work as the main name

**How to fix:** Register gethiddenproperty under each name, with the value as the first result

</details>
<details>
<summary>each name for writing a hidden property works</summary>

**Expected:** each name that the executor has for writing a hidden property does the same work as the main name

**How to fix:** Register sethiddenproperty under each name. A name that does nothing gives no error, so the script never finds out

</details>
<details>
<summary>each name for Instances without a parent works</summary>

**Expected:** each name that the executor has for Instances without a parent does the same work as the main name

**How to fix:** Register getnilinstances under each name, so each call makes a new list of the Instances that exist now

</details>
<!-- checks:end -->

## See also

- [The syn table is complete](The-syn-table-is-complete.md): the names of Synapse X
- [request](../Network/request.md): sends a web request
- [setthreadidentity](../Reflection/setthreadidentity.md): changes the identity
