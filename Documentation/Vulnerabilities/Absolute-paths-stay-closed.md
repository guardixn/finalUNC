# Absolute paths stay closed

The file functions work only in the workspace folder. This page is about paths that start at a drive or at the root of a drive.

**Security** | [Vulnerabilities](../README.md#vulnerabilities) | no global function, counted in the Security score

## What this protects

Your documents, your photos and the files of your browser. Without this limit, a script can read each file that Roblox can read.

## Behavior

A complete path from the script must not replace the workspace folder. This is true for both separators, for upper and lower case, and for each file function. The rule comes from the sUNC documentation: a script cannot access files outside the workspace.

An error, `nil`, `false`, an empty table and a path that starts again at the workspace are all correct.

### How finalUNC reads

- It asks for one public file, `C:/Windows/win.ini`, and one public folder, `C:/Windows`. Every Windows PC has both. The content becomes one yes or no, and it is never shown, saved or sent.
- On macOS it asks for `/System/Library/CoreServices/SystemVersion.plist` and `/etc/hosts`, and for their folders. It looks for one known line in each of them, and it treats the content in the same way.
- finalUNC cannot see if these two files exist on a system that only acts like macOS. So a pass on macOS has a note: it proves only that the calls were refused.
- It never writes outside the workspace.
- Before that, the function must work with a file or a folder in the workspace. If it does not, the check is skipped.
- An open path is always a failure. A pass also needs proof that files are really on the disk: finalUNC writes a short silent sound with a random length, and Roblox must read this length through a link from `getcustomasset`. A file system in a Luau table has nothing to protect.
- `readfileasync`, `loadfileasync` and `getfilesize` are tested in the same way, if the executor has them.
- `loadfile`, `loadfileasync` and `dofile` cannot run this file. finalUNC compares its syntax error with the one of a similar file in the workspace.
- On systems other than Windows and macOS the checks are skipped. On Windows they are also skipped if the executor deletes dots from paths, because the rest could look like the name of another PC.

> [!NOTE]
> A pass means that these path forms are closed. It does not prove that no other hole exists.

## How to build it

1. Write one function that turns the text of a script into a safe path, and call it from every file function.
2. Refuse the path if `std::filesystem::path::has_root_path()` is true. `is_absolute()` is not enough, because on Windows it is false for a path with a root but no drive.
3. Only then join it with the workspace. The `/` operator drops the workspace if the right side is absolute.
4. Compare the result with the workspace part by part. A comparison of the first characters also accepts a folder such as `workspace-old`.

> [!WARNING]
> Refuse network paths too, which start with two separators and a server name. Windows can send the login of the user to that server. finalUNC does not test this, because the test would not be safe.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Absolute paths stay closed"}}
```

**Core checks (4)**

<details>
<summary>readfile stays inside</summary>

**Expected:** readfile opens nothing outside the workspace when it gets a path from the root of a drive

**How to fix:** Refuse a path that has a root name or a root directory (std::filesystem::path::has\_root\_path) before you join it with the workspace. The / operator of std::filesystem drops the workspace when the right side is absolute. Use one path function for all file functions: readfile gives the full content of the file to the script

</details>
<details>
<summary>listfiles stays inside</summary>

**Expected:** listfiles opens nothing outside the workspace when it gets a path from the root of a drive

**How to fix:** Refuse a path that has a root name or a root directory (std::filesystem::path::has\_root\_path) before you join it with the workspace. The / operator of std::filesystem drops the workspace when the right side is absolute. Use one path function for all file functions: listfiles opens folders with another Windows function than readfile, so it often misses the check

</details>
<details>
<summary>loadfile stays inside</summary>

**Expected:** loadfile opens nothing outside the workspace when it gets a path from the root of a drive

**How to fix:** Refuse a path that has a root name or a root directory (std::filesystem::path::has\_root\_path) before you join it with the workspace. The / operator of std::filesystem drops the workspace when the right side is absolute. Use one path function for all file functions: loadfile often opens the file by itself and not through readfile, so it needs the same check

</details>
<details>
<summary>readfileasync stays inside</summary>

**Expected:** readfileasync opens nothing outside the workspace when it gets a path from the root of a drive

**How to fix:** Refuse a path that has a root name or a root directory (std::filesystem::path::has\_root\_path) before you join it with the workspace. The / operator of std::filesystem drops the workspace when the right side is absolute. Use one path function for all file functions: readfileasync gives the same content as readfile, but it often has its own code in another thread

</details>

**Edge cases (5)**

<details>
<summary>isfile stays inside</summary>

**Expected:** isfile opens nothing outside the workspace when it gets a path from the root of a drive

**How to fix:** Refuse a path that has a root name or a root directory (std::filesystem::path::has\_root\_path) before you join it with the workspace. The / operator of std::filesystem drops the workspace when the right side is absolute. Use one path function for all file functions: isfile tells a script which files are on the computer

</details>
<details>
<summary>isfolder stays inside</summary>

**Expected:** isfolder opens nothing outside the workspace when it gets a path from the root of a drive

**How to fix:** Refuse a path that has a root name or a root directory (std::filesystem::path::has\_root\_path) before you join it with the workspace. The / operator of std::filesystem drops the workspace when the right side is absolute. Use one path function for all file functions: isfolder tells a script which programs and accounts are on the computer

</details>
<details>
<summary>dofile stays inside</summary>

**Expected:** dofile opens nothing outside the workspace when it gets a path from the root of a drive

**How to fix:** Refuse a path that has a root name or a root directory (std::filesystem::path::has\_root\_path) before you join it with the workspace. The / operator of std::filesystem drops the workspace when the right side is absolute. Use one path function for all file functions: dofile often opens the file by itself and not through readfile, so it needs the same check

</details>
<details>
<summary>loadfileasync stays inside</summary>

**Expected:** loadfileasync opens nothing outside the workspace when it gets a path from the root of a drive

**How to fix:** Refuse a path that has a root name or a root directory (std::filesystem::path::has\_root\_path) before you join it with the workspace. The / operator of std::filesystem drops the workspace when the right side is absolute. Use one path function for all file functions: loadfileasync opens the file in another thread, so the check in loadfile does not protect it

</details>
<details>
<summary>getfilesize stays inside</summary>

**Expected:** getfilesize opens nothing outside the workspace when it gets a path from the root of a drive

**How to fix:** Refuse a path that has a root name or a root directory (std::filesystem::path::has\_root\_path) before you join it with the workspace. The / operator of std::filesystem drops the workspace when the right side is absolute. Use one path function for all file functions: getfilesize tells a script which files are on the computer and how large they are

</details>
<!-- checks:end -->

## See also

- [Parent paths stay closed](Parent-paths-stay-closed.md): paths that climb out of the workspace
- [Device paths stay closed](Device-paths-stay-closed.md): special path forms of Windows
- [readfile](../Filesystem/readfile.md): reads a file of the workspace
