# delfolder

Deletes a folder in the workspace folder with everything in it.

**Standard** | [Filesystem](../README.md#filesystem) | Also named `deletefolder`

## Syntax

```luau
delfolder(Path: string): ()
```

## Example

```luau
makefolder("example-Temp")
writefile("example-Temp/a.txt", "text")
delfolder("example-Temp")
print(isfolder("example-Temp"), isfile("example-Temp/a.txt")) -- false false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The folder to delete. The path starts at the workspace folder |

## Behavior

- The folder, its files and all inner folders are gone when the call returns.
- Folders with a similar name stay.
- A new folder at the same path is empty.
- Executors differ for a missing folder: some do nothing and some raise an error.
- There is no undo. Never build the path from a variable that can be empty.

## Errors

| When | What happens |
| --- | --- |
| The path leaves the workspace, or is the workspace itself | An error |
| The folder does not exist, or the path is a file | An error on some executors |

## How to build it

1. Resolve the path with the shared function.
2. Refuse the workspace itself, so also `""` and `"."`.
3. Check `is_directory`, because `remove_all` also deletes a plain file.
4. Call `std::filesystem::remove_all` with an error code, and raise an error if it fails.

> [!WARNING]
> Without step 2, one empty variable in a script deletes all files of the user.

- `RemoveDirectoryW` and `rmdir` fail for a folder that is not empty.
- If you write your own loop, delete a link and not the folder that it points to.
- Close each search handle with `FindClose`. An open handle keeps the folder, and the next `makefolder` fails.

finalUNC deletes only folders that it made inside another folder of its own. It never passes a file or a missing path, so review these two cases yourself.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"delfolder"}}
```

**Core checks (3)**

<details>
<summary>deletes an empty folder</summary>

**Expected:** isfolder gives false as soon as delfolder returns

**How to fix:** Delete the resolved path with std::filesystem::remove\_all before you return, and check the error code. If it deleted more than the path, the resolve step loses the last part of the path or does not find it and gives the workspace. Raise an error instead, and never delete the workspace itself

</details>
<details>
<summary>deletes a folder with a file</summary>

**Expected:** the folder and the file in it are gone

**How to fix:** RemoveDirectoryW and rmdir fail if the folder is not empty. Use std::filesystem::remove\_all

</details>
<details>
<summary>keeps a folder with a similar name</summary>

**Expected:** delfolder on One keeps OneMore and the file in it

**How to fix:** Use the exact path. Do not delete each entry that starts with the name

</details>

**Edge cases (2)**

<details>
<summary>deletes all levels</summary>

**Expected:** files and folders two levels below the folder are gone

**How to fix:** Delete with recursion, the content before the folder. A loop over the direct files only leaves the deeper levels

</details>
<details>
<summary>new folder at the same path is empty</summary>

**Expected:** makefolder works directly after delfolder, and the new folder has no old files

**How to fix:** Finish the delete before you return and close all search handles. Windows keeps a folder with an open handle, and then the next makefolder fails

</details>
<!-- checks:end -->

## See also

- [`delfile`](delfile.md): deletes one file
- [`isfolder`](isfolder.md): asks if the folder is there
- [`makefolder`](makefolder.md): makes the folder
