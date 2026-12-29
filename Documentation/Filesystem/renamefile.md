# renamefile

Gives a file in the workspace folder another name.

**Extended** | Filesystem

## Syntax

```luau
renamefile(Path: string, NewPath: string): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The file. The path starts at the workspace folder |
| `NewPath` | `string` | The new path of the file |

## Returns

Nothing.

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

## Example

```luau
writefile("example-draft.txt", "text")
renamefile("example-draft.txt", "example-final.txt")
print(isfile("example-draft.txt"), readfile("example-final.txt")) -- false text
delfile("example-final.txt")
```

## Notes for executor developers

Resolve both paths, check the extension of the new one, check that nothing is there, and call `MoveFileExW` or `std::filesystem::rename`.

> [!WARNING]
> Use the extension filter of `writefile` on the new path. Without it, a script writes `a.txt` and renames it to `a.exe`.

- On POSIX systems, `rename` replaces an existing target without a warning.
- If you copy and delete, use binary mode and delete the source last. After an error, both files must be as before.

## What finalUNC checks

These checks count only after Roblox has loaded a file that `writefile` made. See [how finalUNC proves that a file is real](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| file has the new name and the same bytes | Core | the old path is gone, and the new path has the same 525 binary bytes | Use one MoveFileExW or std::filesystem::rename call on the two resolved paths. If you copy the file, copy it in binary mode and delete the source only after a complete copy |
| existing new path loses no data | Strict | an error with both files unchanged, or no error with the renamed file at the new path | Check if the new path exists before you change anything, and raise an error. Do not delete the source if the rename fails |
| missing file makes nothing | Strict | a rename of a file that does not exist makes no file at the new path | Check that the source is a file before you open the new path for writing. Raise an error if it is not |
| old path can be used again | Strict | a new file at the old path does not change the renamed file | Move the directory entry on the disk. A hard link, or a table in memory that maps the old name to the new one, connects the two paths |
<!-- checks:end -->

## See also

- [`movefile`](movefile.md): the same work, also for another folder
- [`isfile`](isfile.md): asks if the new path is free
- [`writefile`](writefile.md): makes the file
