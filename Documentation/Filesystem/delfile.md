# delfile

Deletes one file from the workspace folder.

**Standard** | [Filesystem](../README.md#filesystem) | Also named `deletefile`

## Syntax

```luau
delfile(Path: string): ()
```

## Example

```luau
writefile("example-old.txt", "text")
delfile("example-old.txt")
print(isfile("example-old.txt")) -- false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The file. The path starts at the workspace folder |

## Behavior

- The file is gone when the call returns.
- Only this file is deleted. A folder stays, also if it is empty.
- You can make a new file at the same path directly after the call.
- Executors differ for a missing file: some do nothing and some raise an error.

## Errors

| When | What happens |
| --- | --- |
| The path leaves the workspace | An error |
| The file does not exist, or the path is a folder | An error on some executors |

## How to build it

Resolve the path with the shared function, check `is_regular_file`, then call `DeleteFileW` or `unlink` and check the result.

> [!WARNING]
> If you cannot resolve a path, raise an error. Never use the workspace folder, or the folder above the file, in its place. finalUNC does not test paths outside of the workspace here, so review this code yourself.

- `std::filesystem::remove` and the C function `remove` also delete an empty folder.
- An open handle from `readfile`, `listfiles` or `getcustomasset` makes Windows refuse or delay the delete.

finalUNC deletes only files that it made in its own folder. If the first call deletes anything else there, the main checks fail and finalUNC does not call the function again.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"delfile"}}
```

**Core checks (2)**

<details>
<summary>file is gone at once</summary>

**Expected:** after delfile returns, isfile gives false and readfile raises an error

**How to fix:** Call DeleteFileW or unlink on the resolved path before you return, and check the result. Do not start the delete on another thread. If it deleted more than the path, the resolve step loses the last part of the path or does not find it and gives the workspace. Raise an error instead

</details>
<details>
<summary>deletes only that file</summary>

**Expected:** delfile on a.txt keeps ab.txt in the same folder

**How to fix:** Use the exact path. Do not search with a wildcard or with the start of the name

</details>

**Edge cases (3)**

<details>
<summary>does not delete a folder</summary>

**Expected:** delfile with the path of an empty folder keeps the folder

**How to fix:** std::filesystem::remove and the C function remove also delete an empty folder. Check is\_regular\_file first, or use DeleteFileW or unlink

</details>
<details>
<summary>deletes a file right after it was read</summary>

**Expected:** a file can be deleted directly after readfile and listfiles used it

**How to fix:** Close each file handle and each FindFirstFileW handle before the function returns. Windows refuses or delays the delete of a file that is still open

</details>
<details>
<summary>path can be used again</summary>

**Expected:** a new file at the same path has only the new content

**How to fix:** Delete the file itself. A mark in memory that says deleted, or a rename to a hidden name, leaves the old content or blocks the path

</details>
<!-- checks:end -->

## See also

- [`delfolder`](delfolder.md): deletes a folder
- [`isfile`](isfile.md): asks if the file is there
- [`writefile`](writefile.md): makes the file
