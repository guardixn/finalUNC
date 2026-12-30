# isfile

Tells if a path exists and is a file. Call it before `readfile` when a file can be missing.

**Standard** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
isfile(Path: string): boolean
```

## Example

```luau
print(isfile("example-data.txt")) -- false
writefile("example-data.txt", "")
print(isfile("example-data.txt")) -- true
delfile("example-data.txt")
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

## How to build it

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

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"isfile"}}
```

**Core checks (5)**

<details>
<summary>true for a file</summary>

**Expected:** exactly true for a file that writefile made

**How to fix:** Return std::filesystem::is\_regular\_file with lua\_pushboolean. A return of 1 or of the file size is not a boolean

</details>
<details>
<summary>false for a missing path</summary>

**Expected:** exactly false, with no error, if nothing exists at the path

**How to fix:** Use the overload of is\_regular\_file with std::error\_code, because the other one can throw. Push false, not nil

</details>
<details>
<summary>false for a folder</summary>

**Expected:** exactly false if the path is a folder

**How to fix:** std::filesystem::exists and GetFileAttributesW also succeed for folders. Use is\_regular\_file, or check FILE\_ATTRIBUTE\_DIRECTORY

</details>
<details>
<summary>true for an empty file</summary>

**Expected:** a file with zero bytes is a file

**How to fix:** Do not use the size of the file, or a read of its first byte, to decide if it exists

</details>
<details>
<summary>cannot see files outside of the workspace</summary>

**Expected:** a path to a system file gives false or an error, never true

**How to fix:** Send the path through the same resolve function as readfile. Many executors protect readfile and writefile but forget isfile, and then a script can find out which programs are installed

</details>

**Edge cases (3)**

<details>
<summary>false inside of a missing folder</summary>

**Expected:** false, with no error, if the parent folder does not exist

**How to fix:** Windows gives ERROR\_PATH\_NOT\_FOUND here and not ERROR\_FILE\_NOT\_FOUND. Treat both, and ENOTDIR on other systems, as false

</details>
<details>
<summary>accepts two separators in a path</summary>

**Expected:** true for Folder//a.txt if Folder/a.txt exists

**How to fix:** Split the path at each separator and drop the empty parts. A script that gets false here writes its settings again and loses the old ones

</details>
<details>
<summary>does not guess from the extension</summary>

**Expected:** false for a folder with a name that ends with .txt

**How to fix:** Ask the file system for the type. Do not decide from a dot in the name

</details>
<!-- checks:end -->

## See also

- [`isfolder`](isfolder.md): the same question for a folder
- [`readfile`](readfile.md): reads the file
- [`listfiles`](listfiles.md): finds the files in a folder
