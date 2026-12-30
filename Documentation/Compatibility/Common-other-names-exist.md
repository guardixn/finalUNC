# Common other names exist

UNC and older executors gave many functions a second name. A script that knows only this name stops with "attempt to call a nil value" when it is missing.

**Standard** | [Compatibility](../README.md#compatibility) | no global function

## Syntax

```luau
hookfunc == hookfunction
```

## Example

```luau
print(hookfunc == hookfunction) --> true
print(queue_on_teleport == queueonteleport) --> true
print(http_request == request, http.request == request) --> true true
```

## Behavior

| Function | Other names |
| --- | --- |
| `request` | `http_request`, `http.request` |
| `queueonteleport` | `queue_on_teleport` |
| `setclipboard` | `toclipboard` |
| `identifyexecutor` | `getexecutorname` |
| `getthreadidentity` | `getidentity`, `getthreadcontext` |
| `setthreadidentity` | `setidentity`, `setthreadcontext` |
| `hookfunction` | `hookfunc`, `replaceclosure` |
| `restorefunction` | `restorefunc` |
| `isexecutorclosure` | `checkclosure`, `isourclosure` |
| `getscriptclosure` | `getscriptfunction` |
| `getscriptbytecode` | `dumpstring` |
| The debug library | Each name also without `debug.`, such as `getconstants` and `setupvalue` |
| `base64encode`, `base64decode` | `base64_encode`, `base64.encode`, `crypt.base64encode`, `crypt.base64_encode`, `crypt.base64.encode`, and the same for decode |
| `lz4compress`, `lz4decompress` | `crypt.lz4compress`, `crypt.lz4decompress` |
| `isrbxactive` | `isgameactive`, `iswindowactive` |
| `keyclick` | `keytap` |
| `cloneref` | `clonereference` |
| `getcallbackvalue` | `getcallbackmember` |
| `gethui` | `get_hidden_gui` |
| `clearqueueonteleport` | `clearteleportqueue`, `clear_teleport_queue` |
| `WebSocket.connect` | `websocket.connect` |

- A name counts only when the executor has the function. A missing function costs points on its own page, not here too.
- This page only asks if the name exists. [Fallback names do the same work](Fallback-names-do-the-same-work.md) asks if it works.

## How to build it

Register each function in a list with all of its names, and put the same C function under each of them:

```cpp
for (const char* name : {"hookfunction", "hookfunc", "replaceclosure"})
{
    lua_pushcclosurek(L, hookfunction, name, 0, nullptr);
    lua_setglobal(L, name);
}
```

A name with a dot, such as `http.request`, is a field of a table. Make the table once, add all of its fields, and make it read-only at the end.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Common other names exist"}}
```

**Core checks (1)**

<details>
<summary>other names for requests, identity and the clipboard</summary>

**Expected:** each function for requests, identity and the clipboard that the executor has is also there under its common other names

**How to fix:** Register the same C function a second time under each missing name. Old scripts know only the old name and stop with an error without it

</details>

**Edge cases (4)**

<details>
<summary>other names for closures</summary>

**Expected:** each function for closures that the executor has is also there under its common other names

**How to fix:** Register the same C function a second time under each missing name. Old scripts know only the old name and stop with an error without it

</details>
<details>
<summary>other names for the debug library</summary>

**Expected:** each function for the debug library that the executor has is also there under its common other names

**How to fix:** Register the same C function a second time under each missing name. Old scripts know only the old name and stop with an error without it

</details>
<details>
<summary>other names for Base64 and LZ4</summary>

**Expected:** each function for Base64 and LZ4 that the executor has is also there under its common other names

**How to fix:** Register the same C function a second time under each missing name. Old scripts know only the old name and stop with an error without it

</details>
<details>
<summary>other names for everything else</summary>

**Expected:** each function for everything else that the executor has is also there under its common other names

**How to fix:** Register the same C function a second time under each missing name. Old scripts know only the old name and stop with an error without it

</details>
<!-- checks:end -->

## See also

- [Fallback names do the same work](Fallback-names-do-the-same-work.md)
- [The syn table is complete](The-syn-table-is-complete.md)
