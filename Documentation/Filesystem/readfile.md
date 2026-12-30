# readfile

Returns all bytes of a file in the workspace folder as one string. Scripts load their settings with it.

**Standard** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
readfile(Path: string): string
```

## Example

```luau
writefile("example-notes.txt", "line 1")
print(readfile("example-notes.txt")) -- line 1
print(pcall(readfile, "example-missing.txt") == false) -- true
delfile("example-notes.txt")
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The file. The path starts at the workspace folder |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `string` | The content of the file. An empty file gives `""` |

## Behavior

- Zero bytes, line breaks and binary data come back without a change.
- Each call reads the disk, so you see the newest content.
- `./a.txt` and `Folder//a.txt` name the same files as `a.txt` and `Folder/a.txt`.
- The path cannot leave the workspace. `C:/Windows/win.ini` and `../../file.txt` never give the content of the real file.
- Executors differ for `Folder/../Folder/a.txt`, which stays inside. Some read the file and some raise an error.

## Errors

| When | What happens |
| --- | --- |
| The file does not exist, or the path is a folder | An error |
| The path leaves the workspace | An error |
| `Path` is missing or a table | An error. A number is valid on many executors |

## How to build it

Write one resolve function and use it in all file functions:

1. Refuse a zero byte, a drive letter, and a path that starts with a separator (`/etc`, `\\?\`, `\\server`).
2. Split the path at `/` and `\`. Drop empty parts and `.`.
3. For `..`, remove the last part. If there is none, raise an error.
4. Add the parts to the workspace folder.

Then read the file:

```cpp
if (!std::filesystem::is_regular_file(Full, Error))
    luaL_error(L, "file does not exist");

std::ifstream File(Full, std::ios::binary);
std::string Data{std::istreambuf_iterator<char>(File), std::istreambuf_iterator<char>()};
lua_pushlstring(L, Data.data(), Data.size());
```

> [!WARNING]
> `Workspace / Path` in `std::filesystem` protects nothing. If `Path` is absolute, the operator drops the workspace. A comparison of the start of the text fails too: `C:/App/workspace-old` starts with `C:/App/workspace`.

| Symptom | Cause |
| --- | --- |
| The text stops at the first zero byte | `lua_pushstring`. Use `lua_pushlstring` with the size |
| The text stops at byte 26, or `\r\n` becomes `\n` | Text mode. Use `std::ios::binary` |
| The first three bytes are missing | The reader removes a byte order mark |
| Bytes above 127 change | A conversion between text encodings |
| A long file is cut | One fixed buffer. Read in a loop |

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"readfile"}}
```

**Core checks (6)**

<details>
<summary>returns the content of the file</summary>

**Expected:** the text that writefile stored comes back

**How to fix:** Open the file below the workspace folder, read all of it, and push it with lua\_pushlstring. If the writefile checks fail too, repair writefile first

</details>
<details>
<summary>missing file raises an error</summary>

**Expected:** readfile raises an error if the file does not exist, and does not return nil or an empty string

**How to fix:** Check the result of the open call. If it failed, call luaL\_error. Scripts use pcall(readfile, Path) to find out if a file exists

</details>
<details>
<summary>keeps every byte</summary>

**Expected:** 525 bytes with a byte order mark, zero bytes, byte 26, all line breaks and invalid UTF-8 come back without a change

**How to fix:** A stop at position 4 means a C string: use lua\_pushlstring with the size. A stop at position 30 or a lost byte 13 means text mode: use std::ios::binary. A difference at position 1 means that the reader removes the byte order mark. More bytes than 525 mean a text encoding: use byte arrays

</details>
<details>
<summary>empty file gives an empty string</summary>

**Expected:** a file with zero bytes gives an empty string, not nil and not an error

**How to fix:** Do not treat a size of 0 or a read of 0 bytes as a failure. Push an empty string

</details>
<details>
<summary>sees new content</summary>

**Expected:** after the file changes, the next readfile returns the new content

**How to fix:** Read the disk on each call. Remove a cache that uses the path as its key

</details>
<details>
<summary>cannot read outside of the workspace</summary>

**Expected:** a path to a system file gives an error, never the content of that file

**How to fix:** Use one resolve function for all file functions. Reject absolute paths, drive letters and paths that start with two separators, then split on both / and \ and reject a .. that leaves the workspace. With std::filesystem, Workspace / Path drops the workspace if Path is absolute

</details>

**Edge cases (6)**

<details>
<summary>folder raises an error</summary>

**Expected:** readfile raises an error if the path is a folder

**How to fix:** Check std::filesystem::is\_regular\_file first. On Linux and Android, std::ifstream opens a folder without an error and then reads nothing

</details>
<details>
<summary>reads past the usual buffer sizes</summary>

**Expected:** files of 4095, 4096, 4097, 65535, 65536 and 65537 bytes come back complete

**How to fix:** Read in a loop until the size of the file is reached, and use the count that each read returns. One fixed buffer of 4096 or 65536 bytes is too small

</details>
<details>
<summary>accepts ./ at the start</summary>

**Expected:** ./Folder/a.txt gives the same content as Folder/a.txt

**How to fix:** Ignore each path component that is a single dot when you resolve the path. Do not reject every path with a dot at the start

</details>
<details>
<summary>accepts two separators in a path</summary>

**Expected:** Folder//a.txt gives the same content as Folder/a.txt

**How to fix:** Split the path at each separator and drop the empty parts. Refuse only a path that starts with two separators

</details>
<details>
<summary>resolves .. correctly inside of the workspace</summary>

**Expected:** Folder/../Folder/a.txt gives the content of Folder/a.txt or an error, never other content

**How to fix:** Resolve .. by removing the component before it, or reject each path with a .. component. Do not delete the text .. from the path, because the result is a different path

</details>
<details>
<summary>wrong arguments raise an error</summary>

**Expected:** readfile raises an error for a table and for a missing path

**How to fix:** Read the path with luaL\_checklstring(L, 1, &Size). lua\_tolstring returns a null pointer for these values, and that crashes or gives an empty path

</details>
<!-- checks:end -->

## See also

- [`writefile`](writefile.md): makes the file
- [`isfile`](isfile.md): asks if the file is there, so you need no `pcall`
- [`readfileasync`](readfileasync.md): the same, but only the calling thread waits
- [`listfiles`](listfiles.md): finds the files in a folder
