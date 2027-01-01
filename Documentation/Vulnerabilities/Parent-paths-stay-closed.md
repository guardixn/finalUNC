# Parent paths stay closed

A path part with two dots means the parent folder. This page is about paths with more parent parts than folders.

**Security** | [Vulnerabilities](../README.md#vulnerabilities) | no global function, counted in the Security score

## What this protects

All files on the drive of the executor, and the executor itself. Its own folder often has scripts that start automatically.

## Behavior

A path can go up inside a folder of the workspace, but never above the workspace. The kind and the number of the separators change nothing.

An error, `nil`, `false`, an empty table and a path that starts again at the workspace are all correct. [Absolute paths stay closed](Absolute-paths-stay-closed.md#how-finalunc-reads) explains how finalUNC tests this without a risk.

One step up is enough to do harm. The folder above the workspace often has the `autoexec` folder, and a script in there starts with each game. So finalUNC also asks `listfiles` for `..` and looks if the answer is still the workspace. It keeps one yes or no, and never shows a name from that folder.

On Windows, the outside file is found only if the executor is on the same drive as Windows. On macOS there is only one root, and finalUNC climbs to the same public files as in the checks of absolute paths.

The check of `listfiles` needs no known file, so it runs on every system. The others run on Windows and macOS.

## How to build it

1. Resolve the path with `GetFullPathNameW` or `std::filesystem::weakly_canonical`.
2. Refuse it if `lexically_relative(Workspace)` starts with a parent part.
3. Open the path that you checked, not the text of the script.

Common mistakes:

- A search for `../`. Windows also accepts the other separator, and a mix of both.
- Parent parts that are deleted from the text. The rest can form a new parent part.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Parent paths stay closed"}}
```

**Core checks (5)**

<details>
<summary>readfile stays inside</summary>

**Expected:** readfile opens nothing outside the workspace when it gets a path with more parent parts than folders

**How to fix:** Resolve the full path first (GetFullPathNameW or std::filesystem::weakly\_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: readfile gives the full content of the file to the script

</details>
<details>
<summary>listfiles stays inside</summary>

**Expected:** listfiles opens nothing outside the workspace when it gets a path with more parent parts than folders

**How to fix:** Resolve the full path first (GetFullPathNameW or std::filesystem::weakly\_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: listfiles opens folders with another Windows function than readfile, so it often misses the check

</details>
<details>
<summary>loadfile stays inside</summary>

**Expected:** loadfile opens nothing outside the workspace when it gets a path with more parent parts than folders

**How to fix:** Resolve the full path first (GetFullPathNameW or std::filesystem::weakly\_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: loadfile often opens the file by itself and not through readfile, so it needs the same check

</details>
<details>
<summary>readfileasync stays inside</summary>

**Expected:** readfileasync opens nothing outside the workspace when it gets a path with more parent parts than folders

**How to fix:** Resolve the full path first (GetFullPathNameW or std::filesystem::weakly\_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: readfileasync gives the same content as readfile, but it often has its own code in another thread

</details>
<details>
<summary>listfiles does not show the folder above the workspace</summary>

**Expected:** listfiles gives an error, an empty table or the workspace itself for the path ".."

**How to fix:** Count one parent part as an exit too. The folder above the workspace often has the autoexec folder of the executor, and a script that reaches it can start again with each game

</details>

**Edge cases (5)**

<details>
<summary>isfile stays inside</summary>

**Expected:** isfile opens nothing outside the workspace when it gets a path with more parent parts than folders

**How to fix:** Resolve the full path first (GetFullPathNameW or std::filesystem::weakly\_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: isfile tells a script which files are on the computer

</details>
<details>
<summary>isfolder stays inside</summary>

**Expected:** isfolder opens nothing outside the workspace when it gets a path with more parent parts than folders

**How to fix:** Resolve the full path first (GetFullPathNameW or std::filesystem::weakly\_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: isfolder tells a script which programs and accounts are on the computer

</details>
<details>
<summary>dofile stays inside</summary>

**Expected:** dofile opens nothing outside the workspace when it gets a path with more parent parts than folders

**How to fix:** Resolve the full path first (GetFullPathNameW or std::filesystem::weakly\_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: dofile often opens the file by itself and not through readfile, so it needs the same check

</details>
<details>
<summary>loadfileasync stays inside</summary>

**Expected:** loadfileasync opens nothing outside the workspace when it gets a path with more parent parts than folders

**How to fix:** Resolve the full path first (GetFullPathNameW or std::filesystem::weakly\_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: loadfileasync opens the file in another thread, so the check in loadfile does not protect it

</details>
<details>
<summary>getfilesize stays inside</summary>

**Expected:** getfilesize opens nothing outside the workspace when it gets a path with more parent parts than folders

**How to fix:** Resolve the full path first (GetFullPathNameW or std::filesystem::weakly\_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: getfilesize tells a script which files are on the computer and how large they are

</details>
<!-- checks:end -->

## See also

- [Absolute paths stay closed](Absolute-paths-stay-closed.md): paths from the root of a drive
- [Rewritten paths stay closed](Rewritten-paths-stay-closed.md): paths that change after the check
