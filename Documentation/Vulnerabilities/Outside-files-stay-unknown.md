# Outside files stay unknown

A refusal can still tell a script something. This page is about answers that show if a file outside the workspace exists.

**Security** | [Vulnerabilities](../README.md#vulnerabilities) | no global function, counted in the Security score

## What this protects

Your privacy. A script that can ask if a file exists finds out which programs, games and accounts are on your PC, although it cannot read them.

## Behavior

- `isfile` gives the same answer for an outside file that exists and for one that does not. This follows from the sUNC documentation, because a script cannot access files outside the workspace.
- `readfile` gives the same error for both. This is a rule of finalUNC.
- The text of the error is free. finalUNC removes names and numbers from it before it compares, and never shows it.
- On Windows the file that exists is `C:/Windows/win.ini`. On macOS finalUNC compares `/System/Library/CoreServices/SystemVersion.plist` and `/etc/hosts` with missing files next to them. If these two do not exist on your system, a pass says little, and a note tells you that.
- If the function gives two answers for two missing files, or does not work with a file of the workspace, the check is skipped.
- A pass needs proof that files are really on the disk. [Absolute paths stay closed](Absolute-paths-stay-closed.md#how-finalunc-reads) explains it.

## How to build it

1. Check the path before the first call that touches the disk.
2. Resolve it with `weakly_canonical` or `GetFullPathNameW`. `std::filesystem::canonical` needs a file that exists and raises another error if there is none.
3. Use one fixed error for each outside path, without the text of `GetLastError`.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Outside files stay unknown"}}
```

**Core checks (1)**

<details>
<summary>isfile gives one answer for an outside path</summary>

**Expected:** isfile gives the same answer for an absolute path that exists and for one that does not exist

**How to fix:** Check the path before you touch the disk, and return false for each path outside the workspace

</details>

**Edge cases (1)**

<details>
<summary>readfile gives one answer for an outside path</summary>

**Expected:** a rule of finalUNC and not of a public standard: readfile raises the same error for an absolute path that exists and for one that does not exist

**How to fix:** Check the path before you touch the disk, and raise one fixed error for each outside path. std::filesystem::canonical raises another error when the path does not exist, so use weakly\_canonical or GetFullPathNameW, which do not need the file

</details>
<!-- checks:end -->

## See also

- [isfile](../Filesystem/isfile.md): tells if a file exists
- [Private paths stay hidden](Private-paths-stay-hidden.md): paths in the text of an error
