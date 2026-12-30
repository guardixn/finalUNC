# renamefile

Gives a file in the workspace folder another name.

**Optional** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
renamefile(Path: string, NewPath: string): ()
```

## Example

```luau
writefile("example-draft.txt", "text")
renamefile("example-draft.txt", "example-final.txt")
print(isfile("example-draft.txt"), readfile("example-final.txt")) -- false text
delfile("example-final.txt")
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The file. The path starts at the workspace folder |
| `NewPath` | `string` | The new path of the file |

## Behavior

- Nothing is at the old path after the call, and the new path has the same bytes.
- A new file at the old path has no connection with the renamed file.
- `NewPath` is a complete path from the workspace in Kawaii, the only executor that documents this function. An executor that reads it as a name in the same folder can pass too, because finalUNC renames a file directly in the workspace.
- If a file is at the new path, Kawaii raises an error. Another executor can replace the file, so check `isfile(NewPath)` first.

## Errors

| When | What happens |
| --- | --- |
| The file does not exist | An error. finalUNC checks only that no new file appears |
| The path leaves the workspace | An error |
| A file is at the new path | An error on some executors |

## How to build it

Resolve both paths, check the extension of the new one, check that nothing is there, and call `MoveFileExW` or `std::filesystem::rename`.

> [!WARNING]
> Use the extension filter of `writefile` on the new path. Without it, a script writes `a.txt` and renames it to `a.exe`.

- On POSIX systems, `rename` replaces an existing target without a warning.
- If you copy and delete, use binary mode and delete the source last. After an error, both files must be as before.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"renamefile"}}
```

**Core checks (1)**

<details>
<summary>file has the new name and the same bytes</summary>

**Expected:** the old path is gone, and the new path has the same 525 binary bytes

**How to fix:** Use one MoveFileExW or std::filesystem::rename call on the two resolved paths. If you copy the file, copy it in binary mode and delete the source only after a complete copy

</details>

**Edge cases (3)**

<details>
<summary>existing new path loses no data</summary>

**Expected:** an error with both files unchanged, or no error with the renamed file at the new path

**How to fix:** Check if the new path exists before you change anything, and raise an error. Do not delete the source if the rename fails

</details>
<details>
<summary>missing file makes nothing</summary>

**Expected:** a rename of a file that does not exist makes no file at the new path

**How to fix:** Check that the source is a file before you open the new path for writing. Raise an error if it is not

</details>
<details>
<summary>old path can be used again</summary>

**Expected:** a new file at the old path does not change the renamed file

**How to fix:** Move the directory entry on the disk. A hard link, or a table in memory that maps the old name to the new one, connects the two paths

</details>
<!-- checks:end -->

## See also

- [`movefile`](movefile.md): the same work, also for another folder
- [`isfile`](isfile.md): asks if the new path is free
- [`writefile`](writefile.md): makes the file
