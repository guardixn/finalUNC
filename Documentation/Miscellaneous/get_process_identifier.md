# get_process_identifier

Returns the process id (PID) that Windows gave to the game. Use it to tell two open clients apart, for example in the name of a file.

**Optional** | Miscellaneous | Aliases: `getprocessidentifier`, `getpid`

> [!NOTE]
> UNC and sUNC do not describe this function. Volt, Athena, Lynx, Madium and Opiumware have it. Seliware has only the name `getpid`.

## Syntax

```luau
get_process_identifier(): number
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Id` | `number` | A whole number above 0. |

## Behavior

- The number stays the same until the game closes. The next start can give another one.
- The Task Manager shows it in the column PID.

## Errors

The function raises no errors.

## Example

```luau
local Id = get_process_identifier()
local Path = `client-{Id}.txt`

print(Id > 0) --> true
print(Path == `client-{get_process_identifier()}.txt`) --> true
```

## Notes for executor developers

Return `GetCurrentProcessId()` with `lua_pushnumber`. A process id can be above 2147483647, so a signed 32-bit push is wrong.

Two similar functions give wrong values: `GetCurrentProcess` returns a handle that is always -1, and `GetCurrentThreadId` changes between threads.

No script can read the process id in another way. finalUNC finds a wrong value, but it shows a good one as skipped. Compare it with the Task Manager.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns one process id | Core | a whole number above 0. A second call and a call from another thread return the same number | Return the result of GetCurrentProcessId with lua_pushnumber. GetCurrentProcess gives a handle that is always -1, and GetCurrentThreadId gives another number on another system thread |
| ignores arguments | Strict | a call with the number 1 returns the same id | Do not read the stack. The function has no parameters, so an argument has no meaning |
<!-- checks:end -->

## See also

- [gethwid](gethwid.md) identifies the computer
