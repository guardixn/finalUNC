# getfilesize

Returns the size of a file in bytes without reading the file.

**Extended** | Filesystem

## Syntax

```luau
getfilesize(Path: string): number
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The file. The path starts at the workspace folder |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Size` | `number` | The number of bytes on the disk |

## Behavior

- An empty file gives 0.
- The number is equal to `#readfile(Path)`. For letters outside of ASCII it is larger than the number of letters.
- The number is correct directly after `writefile` or `appendfile`.

## Errors

| When | What happens |
| --- | --- |
| The file does not exist | An error |
| The path leaves the workspace | An error |

## Example

```luau
writefile("example-size.txt", "12345")
print(getfilesize("example-size.txt")) -- 5
delfile("example-size.txt")
```

## Notes for executor developers

Push `std::filesystem::file_size(Full, Error)` with `lua_pushnumber`.

> [!WARNING]
> If `file_size` fails, it returns the largest `uintmax_t` value. Check the error code and raise an error.

- `lua_pushinteger` takes an `int`, so a file of 2 GB or more gives a wrong number.
- This function shows a hidden mistake. If `writefile` and `readfile` both use text mode, their errors cancel each other, but the size is too large. Repair `writefile` then.

## What finalUNC checks

These checks count only after Roblox has loaded a file that `writefile` made. See [how finalUNC proves that a file is real](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| gives the size in bytes | Core | a file with 12345 as its text has a size of 5 | Return std::filesystem::file_size of the resolved path with lua_pushnumber. Do not return the space that the file uses on the disk |
| empty file has size 0 | Core | the number 0, not nil and not an error | A size of 0 is a correct result. Use the error code to find a failure, not the size |
| counts bytes on the disk | Core | 525 for a file with 525 binary bytes | A larger number means that writefile uses text mode and stores each line break as two bytes, so repair writefile. A smaller number means that getfilesize counts UTF-8 letters or stops at a zero byte |
| sees a longer file | Strict | the size grows from 5 to 8 after an append of 3 bytes | Ask the file system on each call. FindFirstFileW can give an old size from the folder entry, so open the file and use GetFileSizeEx |
| missing file raises an error | Strict | an error if the file does not exist, not 0 and not -1 | file_size with std::error_code returns the largest number if it fails. Check the error code and call luaL_error |
<!-- checks:end -->

## See also

- [`readfile`](readfile.md): reads the content
- [`isfile`](isfile.md): asks if the file is there
- [`appendfile`](appendfile.md): makes the file longer
