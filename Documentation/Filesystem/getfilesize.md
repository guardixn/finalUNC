# getfilesize

Returns the size of a file in bytes without reading the file.

**Optional** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
getfilesize(Path: string): number
```

## Example

```luau
writefile("example-size.txt", "12345")
print(getfilesize("example-size.txt")) -- 5
delfile("example-size.txt")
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

## How to build it

Push `std::filesystem::file_size(Full, Error)` with `lua_pushnumber`.

> [!WARNING]
> If `file_size` fails, it returns the largest `uintmax_t` value. Check the error code and raise an error.

- `lua_pushinteger` takes an `int`, so a file of 2 GB or more gives a wrong number.
- This function shows a hidden mistake. If `writefile` and `readfile` both use text mode, their errors cancel each other, but the size is too large. Repair `writefile` then.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getfilesize"}}
```

**Core checks (3)**

<details>
<summary>gives the size in bytes</summary>

**Expected:** a file with 12345 as its text has a size of 5

**How to fix:** Return std::filesystem::file\_size of the resolved path with lua\_pushnumber. Do not return the space that the file uses on the disk

</details>
<details>
<summary>empty file has size 0</summary>

**Expected:** the number 0, not nil and not an error

**How to fix:** A size of 0 is a correct result. Use the error code to find a failure, not the size

</details>
<details>
<summary>counts bytes on the disk</summary>

**Expected:** 525 for a file with 525 binary bytes

**How to fix:** A larger number means that writefile uses text mode and stores each line break as two bytes, so repair writefile. A smaller number means that getfilesize counts UTF-8 letters or stops at a zero byte

</details>

**Edge cases (2)**

<details>
<summary>sees a longer file</summary>

**Expected:** the size grows from 5 to 8 after an append of 3 bytes

**How to fix:** Ask the file system on each call. FindFirstFileW can give an old size from the folder entry, so open the file and use GetFileSizeEx

</details>
<details>
<summary>missing file raises an error</summary>

**Expected:** an error if the file does not exist, not 0 and not -1

**How to fix:** file\_size with std::error\_code returns the largest number if it fails. Check the error code and call luaL\_error

</details>
<!-- checks:end -->

## See also

- [`readfile`](readfile.md): reads the content
- [`isfile`](isfile.md): asks if the file is there
- [`appendfile`](appendfile.md): makes the file longer
