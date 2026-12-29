# debug.setname

Changes the name of a function, as `debug.info` and tracebacks show it. It does one part of `debug.setinfo`.

**Extended** | Debug | Also: `setname`, `set_name`

## Syntax

```luau
debug.setname(Target: (...any) -> ...any, Name: string): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function | The Luau function to change. Some executors also accept a level. |
| `Name` | string | The new name. |

## Returns

Nothing.

## Behavior

- `debug.info` and `debug.traceback` show the new name.
- All closures of the same source function get it, because they share one Proto.
- Another function with the same old name keeps its name.

## Errors

| When | What happens |
| --- | --- |
| `Target` is a C function | An error in most executors. Lynx renames it. |
| `Target` is not a function | The function raises an error. |

## Example

```luau
local function Original()
    return 1
end

debug.setname(Original, "Renamed")
print(debug.info(Original, "n")) --> Renamed
```

## Notes for executor developers

Point `debugname` of the `Proto` to a new `TString` and call `luaC_objbarrier`. A C function has no Proto. Raise an error for it, or write to `c.debugname`.

**Common mistakes**

- Writing into the bytes of the old string. Each function with an equal name changes too.
- Changing only the answer of `debug.info`. The traceback reads the Proto.
- `l.p` of a C function. The write goes to other memory.

## What finalUNC checks

finalUNC also reads the name with `debug.info` and `debug.traceback` of a game script, because your own `debug` table has no effect on them.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| debug.info gives the new name | Core | the function has the new random name, and it still returns the same value | Write a new TString to Proto.debugname and call luaC_objbarrier |
| the game sees the new name | Core | debug.info of a game script gives the new name too | Write a new TString to Proto.debugname. Each debug.info of the game reads this field, so a changed debug.info of your own is not enough |
| traceback shows the new name | Core | debug.traceback of a game script contains the new name when the function calls it | Change the Proto and not only the result of debug.info. The traceback reads debugname from the Proto |
| C function is refused or keeps working | Strict | debug.setname(math.abs, "abs") raises an error, or math.abs has the name abs and still gives 5 for -5 | Check isC first. A C closure has no Proto, so raise an error or write the name to c.debugname. A write through l.p damages other memory |
| changes all closures of the function | Strict | a second closure of the same source function has the new name too | Write to the Proto that all closures share. Do not keep the new name in a table with the closure as key |
| other functions keep the same name | Strict | of two functions with an equal name, only the one that gets a new name changes | Point debugname to a new TString. Do not write into the bytes of the old one, because Luau uses it for all equal strings |
| value that is not a function raises an error | Strict | a table as target raises an error | Check argument 1 with luaL_checktype before you read the closure |
<!-- checks:end -->

## See also

- [`debug.setinfo`](debug.setinfo.md): also changes the source and the line
- [`debug.info`](debug.info.md): shows the name
- Lynx docs: <https://getlynx.gg/docs/api/debug>
