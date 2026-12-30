# movefile

Moves a file to another path in the workspace folder.

**Optional** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
movefile(Path: string, NewPath: string): ()
```

## Example

```luau
makefolder("example-Archive")
writefile("example-log.txt", "text")
movefile("example-log.txt", "example-Archive/old.txt")
print(isfile("example-log.txt"), readfile("example-Archive/old.txt")) -- false text
delfolder("example-Archive")
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The file. The path starts at the workspace folder |
| `NewPath` | `string` | The complete new path with the file name. It also starts at the workspace folder |

## Behavior

- Nothing is at the old path after the call, and the new path has the same bytes.
- One call can change the folder and the name.
- If the target folder is missing, some executors make it and others raise an error.
- If a file is at the new path, Kawaii raises an error. Another executor can replace the file.
- Kawaii moves only files. No other source says what happens with a folder.

## Errors

| When | What happens |
| --- | --- |
| The file does not exist | An error. finalUNC checks only that no new file appears |
| The path leaves the workspace | An error |
| The target folder is missing, or a file is at the new path | An error on some executors. The file stays at the old path |

## How to build it

Share one function with `renamefile`: resolve both paths, check the extension of the new one, check the source and the target, make the parent folders, then move.

> [!WARNING]
> If you cannot resolve a path, raise an error. If you use the folder above it instead, the call moves a complete folder. finalUNC moves files only between its own folders, so review the other cases yourself.

- Resolve the new path from the workspace, not from the folder of the old one.
- `rename` cannot move a file to another drive. Use `MOVEFILE_COPY_ALLOWED` on Windows, in case the user put a link in the workspace.
- Never delete the source before the target is complete.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"movefile"}}
```

**Core checks (1)**

<details>
<summary>moves a file to another folder with a new name</summary>

**Expected:** One/a.txt is gone, and Two/b.txt has the same 525 binary bytes

**How to fix:** Resolve both arguments from the workspace, then use one MoveFileExW or std::filesystem::rename call. The second argument is a complete path with the file name. Do not resolve it from the folder of the first one

</details>

**Edge cases (3)**

<details>
<summary>existing new path loses no data</summary>

**Expected:** an error with both files unchanged, or no error with the moved file at the new path

**How to fix:** Check if the new path exists before you change anything, and raise an error. Do not delete the source if the move fails

</details>
<details>
<summary>missing target folder loses no data</summary>

**Expected:** the folder is made and the file moves, or an error with the file still at the old path

**How to fix:** Call create\_directories on the parent of the new path before the move. If you copy the file, check that the copy is complete before you delete the source

</details>
<details>
<summary>missing file makes nothing</summary>

**Expected:** a move of a file that does not exist makes no file at the new path

**How to fix:** Check that the source is a file before you open the new path for writing. Raise an error if it is not

</details>
<!-- checks:end -->

## See also

- [`renamefile`](renamefile.md): the same work under another name
- [`makefolder`](makefolder.md): makes the target folder
- [`isfile`](isfile.md): asks if the new path is free
