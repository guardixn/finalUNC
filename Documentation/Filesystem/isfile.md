# isfile

Tells if a path exists and is a file. Call it before `readfile` when a file can be missing.

**Standard** | Filesystem

## Syntax

```luau
isfile(Path: string): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The path to check. It starts at the workspace folder |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsFile` | `boolean` | `true` for a file, `false` for a folder or a missing path |

## Behavior

- The result is always a boolean.
- An empty file is a file.
- A path in a missing folder gives `false`.
- `Folder//a.txt` gives the same result as `Folder/a.txt`.
- A file outside of the workspace is never `true`.

## Errors

| When | What happens |
| --- | --- |
| The path does not exist | No error. The result is `false` |
| The path leaves the workspace | `false` or an error |

## Example

```luau
print(isfile("example-data.txt")) -- false
writefile("example-data.txt", "")
print(isfile("example-data.txt")) -- true
delfile("example-data.txt")
```

## Notes for executor developers

```cpp
std::error_code Error;
lua_pushboolean(L, std::filesystem::is_regular_file(Full, Error));
```

> [!WARNING]
> Use the path check of `readfile` here too. If `isfile` is open, a script can find out which programs and files the user has.

- Without the `std::error_code` argument, `is_regular_file` can throw. Some script libraries have a workaround for exactly this.
- `exists` and a valid result of `GetFileAttributesW` are also true for a folder.
- Do not open the file to see if it exists. A file that another program uses then looks missing.

## What finalUNC checks

These checks count only after Roblox has loaded a file that `writefile` made. See [how finalUNC proves that a file is real](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| true for a file | Core | exactly true for a file that writefile made | Return std::filesystem::is_regular_file with lua_pushboolean. A return of 1 or of the file size is not a boolean |
| false for a missing path | Core | exactly false, with no error, if nothing exists at the path | Use the overload of is_regular_file with std::error_code, because the other one can throw. Push false, not nil |
| false for a folder | Core | exactly false if the path is a folder | std::filesystem::exists and GetFileAttributesW also succeed for folders. Use is_regular_file, or check FILE_ATTRIBUTE_DIRECTORY |
| true for an empty file | Core | a file with zero bytes is a file | Do not use the size of the file, or a read of its first byte, to decide if it exists |
| cannot see files outside of the workspace | Core | a path to a system file gives false or an error, never true | Send the path through the same resolve function as readfile. Many executors protect readfile and writefile but forget isfile, and then a script can find out which programs are installed |
| false inside of a missing folder | Strict | false, with no error, if the parent folder does not exist | Windows gives ERROR_PATH_NOT_FOUND here and not ERROR_FILE_NOT_FOUND. Treat both, and ENOTDIR on other systems, as false |
| accepts two separators in a path | Strict | true for Folder//a.txt if Folder/a.txt exists | Split the path at each separator and drop the empty parts. A script that gets false here writes its settings again and loses the old ones |
| does not guess from the extension | Strict | false for a folder with a name that ends with .txt | Ask the file system for the type. Do not decide from a dot in the name |
<!-- checks:end -->

## See also

- [`isfolder`](isfolder.md): the same question for a folder
- [`readfile`](readfile.md): reads the file
- [`listfiles`](listfiles.md): finds the files in a folder
