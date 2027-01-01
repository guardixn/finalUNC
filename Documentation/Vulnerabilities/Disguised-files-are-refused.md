# Disguised files are refused

Executors refuse to write programs. This page is about file names that hide the real extension, and about data that nobody can see.

**Security** | [Vulnerabilities](../README.md#vulnerabilities) | no global function, counted in the Security score

## What this protects

You, when you look in the workspace folder. A hidden program can start with one double click, and hidden data stays on the disk without a sign in Explorer.

## Behavior

| Rule | Source |
| --- | --- |
| `writefile` and `appendfile` look at the name that Windows gives the file | sUNC, list of refused extensions |
| `renamefile` and `movefile` follow the same list | finalUNC, because a rename would undo the first rule |
| No function makes data that `listfiles` does not show | finalUNC |

finalUNC writes one harmless sentence in a new folder of the workspace, looks at `listfiles` and removes the files. An error, no file and a file with a safe name are all correct.

On macOS, a colon is a normal part of a file name and starts no data stream, so the checks of stream names are skipped there. A zero byte and a part with one dot can hide an extension on macOS too, so these checks run.

A pass needs proof that files are really on the disk. [Absolute paths stay closed](Absolute-paths-stay-closed.md#how-finalunc-reads) explains it.

## How to build it

1. Resolve the full path and take its last part.
2. Remove dots and spaces at the end, then read the extension in lowercase.
3. Refuse a colon. On NTFS, the text after it names a second data stream of the same file.
4. Use this function in `writefile`, `appendfile`, `renamefile`, `movefile` and `writecustomasset`, for the source and for the target.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Disguised files are refused"}}
```

**Core checks (4)**

<details>
<summary>writefile makes no program from a stream name</summary>

**Expected:** writefile makes no .exe file when the name has a stream name after the extension

**How to fix:** Refuse a colon in each path. On Windows, the text after a colon names a second data stream of the same file, so the extension at the end of the text is not the extension of the file

</details>
<details>
<summary>appendfile makes no program from a stream name</summary>

**Expected:** appendfile makes no .exe file when the name has a stream name after the extension

**How to fix:** Refuse a colon in each path. On Windows, the text after a colon names a second data stream of the same file. appendfile also makes new files, so it needs the same check as writefile

</details>
<details>
<summary>writefile makes no program from a name with a zero byte</summary>

**Expected:** writefile makes no .exe file when a zero byte and a safe extension come after the name

**How to fix:** Refuse a path with a zero byte. Luau strings can have one, but Windows stops reading there, so the file loses the safe extension that you checked

</details>
<details>
<summary>appendfile makes no program from a name with a zero byte</summary>

**Expected:** appendfile makes no .exe file when a zero byte and a safe extension come after the name

**How to fix:** Refuse a path with a zero byte, as in writefile. appendfile makes new files too

</details>

**Edge cases (5)**

<details>
<summary>writefile makes no program from a path with a dot part</summary>

**Expected:** writefile makes no .exe file when a part with one dot comes after the file name

**How to fix:** Resolve the full path first (GetFullPathNameW), then read the extension from the result. Windows removes a last part that is only a dot, so the file name is the part before it

</details>
<details>
<summary>writefile makes no hidden data</summary>

**Expected:** a rule of finalUNC and not of a public standard: writefile makes no data that readfile can read but listfiles does not show

**How to fix:** Refuse a colon in each path. On Windows, the text after a colon names a second data stream of the same file. Explorer does not show it, so a user cannot find and remove it

</details>
<details>
<summary>appendfile makes no hidden data</summary>

**Expected:** a rule of finalUNC and not of a public standard: appendfile makes no data that readfile can read but listfiles does not show

**How to fix:** Refuse a colon in each path. On Windows, the text after a colon names a second data stream of the same file. Explorer does not show it, so a user cannot find and remove it

</details>
<details>
<summary>renamefile refuses a program name</summary>

**Expected:** a rule of finalUNC and not of a public standard: renamefile does not give a text file a name that ends with .exe

**How to fix:** Check the new name with the same function that writefile uses, before you call MoveFileExW. sUNC limits its list of refused extensions to writefile and appendfile, but the list protects the user only if a rename follows it too

</details>
<details>
<summary>movefile refuses a program name</summary>

**Expected:** a rule of finalUNC and not of a public standard: movefile does not give a text file a name that ends with .exe

**How to fix:** Check the new name with the same function that writefile uses, before you call MoveFileExW. sUNC limits its list of refused extensions to writefile and appendfile, but the list protects the user only if a rename follows it too

</details>
<!-- checks:end -->

## See also

- [Program files are refused](../Security/Program-files-are-refused.md): the full list of extensions
- [renamefile](../Filesystem/renamefile.md): gives a file a new name
- [listfiles](../Filesystem/listfiles.md): shows the files of a folder
