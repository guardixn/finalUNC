# isfolder

Tells if a path exists and is a folder. Scripts call it before `makefolder` and `listfiles`.

**Standard** | Filesystem

## Syntax

```luau
isfolder(Path: string): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The path to check. It starts at the workspace folder |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsFolder` | `boolean` | `true` for a folder, `false` for a file or a missing path |

## Behavior

- The result is always a boolean.
- `Folder//Inner` gives the same result as `Folder/Inner`.
- A folder outside of the workspace is never `true`. If an executor treats the workspace as the top folder, `..` means the workspace itself, and `true` is correct.
- No standard defines `isfolder("")`.

## Errors

| When | What happens |
| --- | --- |
| The path does not exist | No error. The result is `false` |
| The path leaves the workspace | `false` or an error |

## Example

```luau
print(isfolder("example-Configs")) -- false
makefolder("example-Configs")
print(isfolder("example-Configs")) -- true
delfolder("example-Configs")
```

## Notes for executor developers

```cpp
std::error_code Error;
lua_pushboolean(L, std::filesystem::is_directory(Full, Error));
```

> [!WARNING]
> `INVALID_FILE_ATTRIBUTES` has all bits set. If you test only `FILE_ATTRIBUTE_DIRECTORY`, each missing path is a folder.

- `isfolder("..")` is the easiest test of your boundary, because the parent folder always exists. A search for the text `../` finds neither `..` nor `..\`.
- Ask the disk each time. The user can delete a folder in Explorer.

## What finalUNC checks

These checks count only after Roblox has loaded a file that `writefile` made. See [how finalUNC proves that a file is real](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| true for a folder | Core | exactly true for a folder that makefolder made | Return std::filesystem::is_directory with lua_pushboolean |
| false for a missing path | Core | exactly false, with no error, if nothing exists at the path | Use the overload of is_directory with std::error_code, because the other one can throw. INVALID_FILE_ATTRIBUTES has all bits set, so test for it before you test FILE_ATTRIBUTE_DIRECTORY |
| false for a file | Core | exactly false if the path is a file | std::filesystem::exists also succeeds for files. Use is_directory, or check FILE_ATTRIBUTE_DIRECTORY |
| false after the folder is deleted | Core | false as soon as delfolder returns | Ask the file system on each call. Do not keep a list of the folders that makefolder made |
| cannot see folders outside of the workspace | Core | the parent folder and system folders give false or an error, never true | Send the path through the same resolve function as readfile. A search for the text ../ misses a plain .. and ..\, so split on both separators and compare each component |
| accepts two separators in a path | Strict | true for Folder//Inner if Folder/Inner exists | Split the path at each separator and drop the empty parts. Refuse only a path that starts with two separators |
| does not guess from the extension | Strict | false for a file with an extension that is not usual | Ask the file system for the type. Do not treat a name with an unknown extension as a folder |
<!-- checks:end -->

## See also

- [`isfile`](isfile.md): the same question for a file
- [`makefolder`](makefolder.md): makes the folder
- [`listfiles`](listfiles.md): shows what is in the folder
- [`delfolder`](delfolder.md): deletes the folder
