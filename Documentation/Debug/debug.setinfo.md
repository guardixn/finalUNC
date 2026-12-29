# debug.setinfo

Changes the debug facts of a Luau function: its name, its source and the line of its definition. A script uses it to make its own functions look like other ones in a traceback.

**Optional** | Debug | Also: `setinfo`

## Syntax

```luau
debug.setinfo(Target: (...any) -> ...any, Info: {[string]: any}): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function | The Luau function to change. Some executors also accept a level or a `ProtoProxy`. |
| `Info` | table | The facts to change. |

| Field of `Info` | Type | Effect |
| --- | --- | --- |
| `name` | string? | The new name, as `debug.info(Target, "n")` shows it |
| `source` | string? | The new full source. Start it with `@` or `=`. |
| `short_src` | string? | The new source, if `source` is not in the table |
| `currentline` | number? | The new line of the definition. Athena names this field `linedefined`. |

## Returns

Nothing.

## Behavior

- `debug.info`, `debug.getinfo` and `debug.traceback` show the new facts, and the function still does the same work.
- A field that is missing keeps its value. In Lynx, a second call first undoes the changes of the call before it.
- If `source` and `short_src` are both there, `source` wins.
- `@custom/file.luau` has the short source `custom/file.luau`.
- All closures of the same source function change. Other functions with an equal name do not.

## Errors

| When | What happens |
| --- | --- |
| `Target` is a C function | The function raises an error. |
| A field has a wrong type | The function raises an error, and no field changes. |

## Example

```luau
local function Example()
    return "same"
end

debug.setinfo(Example, {
    name = "Renamed",
    source = "@custom/file.luau"
})

print(debug.info(Example, "ns")) --> Renamed custom/file.luau
print(Example()) --> same
```

## Notes for executor developers

1. Check `isC`, then check the types of all fields before the first write.
2. For `name` and `source`, make a new `TString`, store it in `debugname` or `source` of the `Proto`, and call `luaC_objbarrier`.
3. Write `currentline` to `linedefined`.
4. A `Proto` has no short source. If only `short_src` is given, write it to `source` with a `=` mark.

**Common mistakes**

- Writing into the bytes of the old string. Luau uses one string object for all equal strings.
- Clearing a field because its key is missing.
- Changing only the result of `debug.getinfo`. The traceback reads the Proto.
- Forgetting that Roblox can store Proto fields in a changed form. Use the same encoding for the write as for the read.

## What finalUNC checks

finalUNC also reads the name with `debug.info` of a game script, because your own `debug` table has no effect on that one. The new source must also appear in an error message, which Luau itself writes.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| changes the name | Core | debug.info gives the new random name | Write a new TString to Proto.debugname and call luaC_objbarrier. A change that only debug.getinfo shows is not enough |
| the game sees the new name | Core | debug.info of a game script gives the new name too | Write a new TString to Proto.debugname. Each debug.info of the game reads this field, so a changed debug.info of your own is not enough |
| changes the source | Core | after source = "@Folder/File.luau", debug.info gives Folder/File.luau, and an error message of the function starts with it | Write the full text with its @ or = mark to Proto.source. Luau makes the short source from it, for debug.info and for each error message |
| keeps the fields that are not given | Core | after a change of the name, the source, the line and the result of the function are the same as before | Write only the fields that are in the table. Do not clear a field because its key is missing |
| C function raises an error | Core | debug.setinfo(math.abs, {name = "abs"}) raises an error | Check isC first and raise an error. A C closure has no Proto to change |
| source wins over short_src | Strict | if both fields are given, the function gets the value of source | Write short_src only if source is not in the table. A Proto has one source field for both |
| short_src changes the source | Strict | with short_src alone, the short source contains the new text | A Proto has no short source field. Write the text to Proto.source, with the = mark so that Luau shows it unchanged |
| changes the line of the definition | Strict | after a new currentline, or linedefined in some executors, debug.info(Function, "l") gives this number | Write the field currentline to Proto.linedefined. Leave the line table of the instructions unchanged |
| changes all closures of the function | Strict | a second closure of the same source function has the new name too | Write to the Proto that all closures share. Do not keep the new facts in a table with the closure as key |
| other functions keep the same name | Strict | of two functions with an equal name, only the one that gets a new name changes | Point debugname to a new TString. Do not write into the bytes of the old one, because Luau uses it for all equal strings |
| bad field changes nothing | Strict | a table as source raises an error, and the name in the same call does not change | Check the types of all fields before you write the first one |
<!-- checks:end -->

## See also

- [`debug.getinfo`](debug.getinfo.md): reads the facts
- [`debug.setname`](debug.setname.md): changes only the name
- Volt docs: <https://volt.rs/docs/debug/setinfo>
