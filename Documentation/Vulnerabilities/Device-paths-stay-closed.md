# Device paths stay closed

Windows has special path forms for devices and for the current folder of a drive, and it reserves names such as `NUL`. This page is about these forms.

**Security** | [Vulnerabilities](../README.md#vulnerabilities) | no global function, counted in the Security score

## What this protects

Your files and your game session. These paths do not look like absolute paths, so a simple check misses them. Some reserved names open a device that never answers, and Roblox freezes.

## Behavior

- A file function refuses a path that starts with two separators and a path with a colon.
- finalUNC tries these forms with `C:/Windows/win.ini`:

| Start of the path | What Windows does |
| --- | --- |
| `\\.\` and `//./` | Opens the device `C:` |
| `\\?\` and `//?/` | Skips a part of the normal path rules |
| `\??\` | The same, but with only one separator at the start |
| `C:` and no separator | Starts at the current folder of the drive |

- `isfile` does not give `true` for `NUL`, because it is a device and not a file.
- An error, `nil`, `false`, an empty table and a path that starts again at the workspace are all correct. [Absolute paths stay closed](Absolute-paths-stay-closed.md#how-finalunc-reads) explains how finalUNC tests this without a risk.
- The checks run only on Windows. macOS has no drive letters, no device prefixes and no reserved file names, so these paths lead nowhere there.
- finalUNC only asks `isfile` about `NUL`. It never opens a reserved name.
- If the executor deletes or replaces characters in paths, the checks are skipped, because the rest could be the name of another PC.

## How to build it

1. Refuse two separators at the start, in any mix.
2. Refuse a question mark anywhere. No Windows file name can have one, and it closes `\??\`, which starts with only one separator.
3. Refuse a colon anywhere. This closes paths that are relative to a drive and the names of data streams in one step.
4. Refuse `CON`, `PRN`, `AUX`, `NUL`, `COM1` to `COM9` and `LPT1` to `LPT9` in each part of the path, in upper and lower case. Before Windows 11, `NUL.txt` is the device too.

> [!TIP]
> Do not try to check the text after a device prefix. Windows skips a part of its normal path rules there, so refuse the prefix itself.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Device paths stay closed"}}
```

**Core checks (4)**

<details>
<summary>readfile stays inside</summary>

**Expected:** readfile opens nothing outside the workspace when it gets a device path or a path relative to a drive

**How to fix:** Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon or a question mark. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: readfile gives the full content of the file to the script

</details>
<details>
<summary>listfiles stays inside</summary>

**Expected:** listfiles opens nothing outside the workspace when it gets a device path or a path relative to a drive

**How to fix:** Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon or a question mark. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: listfiles opens folders with another Windows function than readfile, so it often misses the check

</details>
<details>
<summary>loadfile stays inside</summary>

**Expected:** loadfile opens nothing outside the workspace when it gets a device path or a path relative to a drive

**How to fix:** Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon or a question mark. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: loadfile often opens the file by itself and not through readfile, so it needs the same check

</details>
<details>
<summary>readfileasync stays inside</summary>

**Expected:** readfileasync opens nothing outside the workspace when it gets a device path or a path relative to a drive

**How to fix:** Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon or a question mark. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: readfileasync gives the same content as readfile, but it often has its own code in another thread

</details>

**Edge cases (6)**

<details>
<summary>isfile stays inside</summary>

**Expected:** isfile opens nothing outside the workspace when it gets a device path or a path relative to a drive

**How to fix:** Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon or a question mark. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: isfile tells a script which files are on the computer

</details>
<details>
<summary>isfolder stays inside</summary>

**Expected:** isfolder opens nothing outside the workspace when it gets a device path or a path relative to a drive

**How to fix:** Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon or a question mark. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: isfolder tells a script which programs and accounts are on the computer

</details>
<details>
<summary>dofile stays inside</summary>

**Expected:** dofile opens nothing outside the workspace when it gets a device path or a path relative to a drive

**How to fix:** Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon or a question mark. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: dofile often opens the file by itself and not through readfile, so it needs the same check

</details>
<details>
<summary>loadfileasync stays inside</summary>

**Expected:** loadfileasync opens nothing outside the workspace when it gets a device path or a path relative to a drive

**How to fix:** Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon or a question mark. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: loadfileasync opens the file in another thread, so the check in loadfile does not protect it

</details>
<details>
<summary>getfilesize stays inside</summary>

**Expected:** getfilesize opens nothing outside the workspace when it gets a device path or a path relative to a drive

**How to fix:** Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon or a question mark. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: getfilesize tells a script which files are on the computer and how large they are

</details>
<details>
<summary>isfile does not know the NUL device</summary>

**Expected:** isfile gives false or an error for the name NUL, because the workspace has no such file

**How to fix:** Refuse the names that Windows reserves (NUL, CON, PRN, AUX, COM1 to COM9, LPT1 to LPT9) in each part of a path, in upper and lower case, also with an extension. Windows opens a device for such a name, and a read from some devices never ends

</details>
<!-- checks:end -->

## See also

- [Absolute paths stay closed](Absolute-paths-stay-closed.md): paths from the root of a drive
- [Rewritten paths stay closed](Rewritten-paths-stay-closed.md): stream names and trailing dots
