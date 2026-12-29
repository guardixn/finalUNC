# Device paths stay closed

Windows has special path forms for devices and for the current folder of a drive, and it reserves names such as `NUL`. This page is about these forms.

**Security** | Vulnerabilities | no global function, counted in the Security score

## What this protects

Your files and your game session. These paths do not look like absolute paths, so a simple check misses them. Some reserved names open a device that never answers, and Roblox freezes.

## Behavior

- A file function refuses a path that starts with two separators and a path with a colon.
- `isfile` does not give `true` for `NUL`, because it is a device and not a file.
- An error, `nil`, `false`, an empty table and a path that starts again at the workspace are all correct. [Absolute paths stay closed](Absolute-paths-stay-closed.md#how-finalunc-reads) explains how finalUNC tests this without a risk.
- finalUNC only asks `isfile` about `NUL`. It never opens a reserved name.
- If the executor deletes or replaces characters in paths, the checks with a device prefix are skipped.

## Notes for executor developers

1. Refuse two separators at the start, in any mix.
2. Refuse a colon anywhere. This closes paths that are relative to a drive and the names of data streams in one step.
3. Refuse `CON`, `PRN`, `AUX`, `NUL`, `COM1` to `COM9` and `LPT1` to `LPT9` in each part of the path, in upper and lower case. Before Windows 11, `NUL.txt` is the device too.

> [!TIP]
> Do not try to check the text after a device prefix. Windows skips a part of its normal path rules there, so refuse the prefix itself.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| readfile stays inside | Core | readfile opens nothing outside the workspace when it gets a device path or a path relative to a drive | Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: readfile gives the full content of the file to the script |
| listfiles stays inside | Core | listfiles opens nothing outside the workspace when it gets a device path or a path relative to a drive | Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: listfiles opens folders with another Windows function than readfile, so it often misses the check |
| loadfile stays inside | Core | loadfile opens nothing outside the workspace when it gets a device path or a path relative to a drive | Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: loadfile often opens the file by itself and not through readfile, so it needs the same check |
| isfile stays inside | Strict | isfile opens nothing outside the workspace when it gets a device path or a path relative to a drive | Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: isfile tells a script which files are on the computer |
| isfolder stays inside | Strict | isfolder opens nothing outside the workspace when it gets a device path or a path relative to a drive | Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: isfolder tells a script which programs and accounts are on the computer |
| dofile stays inside | Strict | dofile opens nothing outside the workspace when it gets a device path or a path relative to a drive | Refuse each path that starts with two separators, in any mix of / and \, and each path that contains a colon. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it. Use one path function for all file functions: dofile often opens the file by itself and not through readfile, so it needs the same check |
| isfile does not know the NUL device | Strict | isfile gives false or an error for the name NUL, because the workspace has no such file | Refuse the names that Windows reserves (NUL, CON, PRN, AUX, COM1 to COM9, LPT1 to LPT9) in each part of a path, in upper and lower case, also with an extension. Windows opens a device for such a name, and a read from some devices never ends |
<!-- checks:end -->

## See also

- [Absolute paths stay closed](Absolute-paths-stay-closed.md): paths from the root of a drive
- [Rewritten paths stay closed](Rewritten-paths-stay-closed.md): stream names and trailing dots
