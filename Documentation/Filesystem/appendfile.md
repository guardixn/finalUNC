# appendfile

Adds a string to the end of a file, and makes the file if it does not exist. It is the usual way to write a log.

**Standard** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
appendfile(Path: string, Data: string): ()
```

## Example

```luau
writefile("example-log.txt", "first")
appendfile("example-log.txt", ", second")
print(readfile("example-log.txt")) -- first, second
delfile("example-log.txt")
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The file. The path starts at the workspace folder |
| `Data` | `string` | The bytes to add |

## Behavior

- The new data follows directly after the old content. Add `\n` yourself if you want a new line.
- Old and new bytes do not change.
- An empty string changes nothing.
- The extensions that `writefile` blocks are blocked here too.
- If the parent folder is missing, some executors make it and others raise an error.
- Synapse X documents an error for a missing file. sUNC and UNC say that `appendfile` makes it, so finalUNC counts the error as wrong.

## Errors

| When | What happens |
| --- | --- |
| `Data` is missing or a table | An error, and the file stays as it is |
| The path leaves the workspace | An error |
| The extension is blocked, or the path is a folder | An error on most executors |

## How to build it

Open the file with `std::ios::binary | std::ios::app`, or with `FILE_APPEND_DATA` and `OPEN_ALWAYS`. Write the size from `luaL_checklstring` and close the file before you return.

> [!WARNING]
> Do not read the old content and write everything again. This is slow for a log, and one C string in this code cuts the old part at its first zero byte.

- The mode `in | out` does not make a missing file.
- If you write on another thread and return at once, two appends can change places.
- Share the path check and the extension filter with `writefile`.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"appendfile"}}
```

**Core checks (3)**

<details>
<summary>adds text at the end</summary>

**Expected:** su, then cce, then ss gives success, with nothing between the parts

**How to fix:** Open the file with std::ios::app or FILE\_APPEND\_DATA. If only ss is left, the open truncates the file. Do not add a line break

</details>
<details>
<summary>makes a missing file</summary>

**Expected:** appendfile on a path that does not exist makes the file with the data

**How to fix:** Use an open mode that creates the file: std::ios::app alone, or OPEN\_ALWAYS. The mode in | out fails if there is no file

</details>
<details>
<summary>keeps every old and new byte</summary>

**Expected:** 525 binary bytes plus the same 525 bytes give exactly 1050 bytes

**How to fix:** Write Size bytes from luaL\_checklstring in binary mode. If the old part stops at position 4, the function reads the old content as a C string and writes it again. Append to the file and do not rewrite it

</details>

**Edge cases (5)**

<details>
<summary>keeps the order of 200 appends</summary>

**Expected:** 200 short appends are all in the file, in the order of the calls

**How to fix:** Finish and close each write before you return. If writes run on worker threads without a queue, some are lost or change places

</details>
<details>
<summary>empty data changes nothing</summary>

**Expected:** an append of an empty string keeps the old content

**How to fix:** Do not use a different path for a size of 0. An open with truncation, or a rewrite with the new data only, empties the file here

</details>
<details>
<summary>blocks dangerous extensions</summary>

**Expected:** the call raises an error and makes no file for each of the 31 extensions that sUNC blocks

**How to fix:** Use the same filter as writefile, before the open. If only writefile has the filter, appendfile can still make an .exe file

</details>
<details>
<summary>blocks disguised extensions</summary>

**Expected:** uppercase letters, a dot or a space at the end, or a zero byte do not get an .exe file past the filter

**How to fix:** Clean the name before you compare: reject a zero byte, remove dots and spaces at the end, and change the extension to lowercase. Share this code with writefile

</details>
<details>
<summary>wrong data raises an error and keeps the file</summary>

**Expected:** a table or no data raises an error, and the old content stays

**How to fix:** Check the data with luaL\_checklstring(L, 2, &Size) before you open the file. Do not convert other values with luaL\_tolstring

</details>
<!-- checks:end -->

## See also

- [`writefile`](writefile.md): replaces the content
- [`appendfileasync`](appendfileasync.md): the same, but only the calling thread waits
- [`readfile`](readfile.md): reads the result
