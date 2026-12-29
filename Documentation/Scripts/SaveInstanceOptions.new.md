# SaveInstanceOptions.new

Makes an options object for `saveinstance` and `saveplace`. Executors with this object usually refuse a plain table.

**Optional** | Scripts

## Syntax

```luau
SaveInstanceOptions.new(): SaveInstanceOptions
```

## Parameters

This function has no parameters.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Options` | `SaveInstanceOptions` | A new object with the fields below |

## Behavior

| Field | Type | Default | Meaning |
| --- | --- | --- | --- |
| `FilePath` | `string` | `""` | The path in the workspace folder. If it is empty, the executor chooses a name |
| `IgnoreArchivable` | `boolean` | `false` | Also saves instances with `Archivable = false` |
| `SavePlayerCharacters` | `boolean` | `false` | Saves the characters |
| `SavePlayers` | `boolean` | `false` | Saves the `Player` instances |
| `DisableCompression` | `boolean` | `false` | Writes a binary file without compression |
| `DecompileScripts` | `boolean` | `true` | Stores the decompiled source of scripts |
| `SaveNonCreatable` | `boolean` | `false` | Saves instances that a script cannot create, as folders |
| `SaveNilInstances` | `boolean` | `false` | Also saves instances without a parent |
| `CopyToClipboard` | `boolean` | `false` | Copies the result for Studio |
| `IgnoreList` | `{Instance}` | `{}` | Instances that are left out |
| `DecompilerOptions` | `DecompilerOptions` | a new object | The settings for the decompiler |

- Each call gives a separate object.
- A read of `IgnoreList` gives a read-only copy. To change the list, assign a complete new table.

## Errors

| When | What happens |
| --- | --- |
| A script changes the table that `IgnoreList` returned | An error, because the table is read-only |

## Example

```luau
local Options = SaveInstanceOptions.new()

print(Options.DecompileScripts) -- true
Options.FilePath = "part.rbxm"
Options.IgnoreList = {workspace.CurrentCamera}
print(#Options.IgnoreList) -- 1
```

## Notes for executor developers

Allocate a new object in each call and set each default. A script that changes one field depends on the defaults of all others.

> [!TIP]
> Freeze the table that a read of `IgnoreList` returns. Without this, `table.insert(Options.IgnoreList, Part)` changes only a copy, and nobody sees why the instance is still in the file.

Hold a reference to each instance in the list, so it stays valid until the save runs.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| has the documented defaults | Core | FilePath is an empty string, DecompileScripts is true and SaveNilInstances is false | Set every field when you make the object. A caller that changes one field depends on the defaults of the others |
| keeps the values that you set | Core | FilePath and DisableCompression give the values that were written to them | Store each written field in the object. saveinstance reads the same storage later |
| makes separate objects | Strict | a change to one object does not change another object | Allocate new storage in each call. Do not return one shared object |
| takes a complete IgnoreList | Strict | after you assign a table with a Folder, IgnoreList contains the Folder | Copy the instances from the assigned table, and build a table from them when the field is read |
| IgnoreList is a read-only copy | Strict | table.insert on the table that you read raises an error, because it cannot change the options | Freeze the copy that the read returns. Without this, a change to the copy is lost and nobody sees why |
<!-- checks:end -->

## See also

- [`saveinstance`](saveinstance.md): saves one instance with these options
- [`saveplace`](saveplace.md): saves the whole place with these options
- [`DecompilerOptions.new`](DecompilerOptions.new.md): the type of the field `DecompilerOptions`
