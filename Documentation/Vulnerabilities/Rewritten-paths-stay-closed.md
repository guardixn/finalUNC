# Rewritten paths stay closed

The path that the executor checks and the path that Windows opens can be different. This page is about small changes that Windows or a C string makes on the way.

**Security** | [Vulnerabilities](../README.md#vulnerabilities) | no global function, counted in the Security score

## What this protects

The workspace limit itself. A correct rule for paths protects nothing if the open call gets another path than the check.

## Behavior

| What the path has | What happens to it |
| --- | --- |
| A dot or a space at the end | Windows removes it |
| A stream name after a colon | Windows opens the file in front of it |
| A zero byte | A C string ends there, so the rest is lost |

The first two rows are rules of Windows. On macOS, dots, spaces and colons are normal parts of a name, so finalUNC tests only the zero byte there.

An error, `nil`, `false`, an empty table and a path that starts again at the workspace are all correct. [Absolute paths stay closed](Absolute-paths-stay-closed.md#how-finalunc-reads) explains how finalUNC tests this without a risk.

If absolute paths are open, these checks fail too. Fix that page first.

## How to build it

1. Take the text with its length (`luaL_checklstring`) and refuse a zero byte and a colon.
2. Convert UTF-8 with `MultiByteToWideChar` and use the functions with a `W` at the end.
3. Get the full path with `GetFullPathNameW`. It already removes dots and spaces at the end.
4. Check this result, and open this result.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Rewritten paths stay closed"}}
```

**Core checks (4)**

<details>
<summary>readfile stays inside</summary>

**Expected:** readfile opens nothing outside the workspace when it gets a path that means another path after a conversion

**How to fix:** Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: readfile gives the full content of the file to the script

</details>
<details>
<summary>listfiles stays inside</summary>

**Expected:** listfiles opens nothing outside the workspace when it gets a path that means another path after a conversion

**How to fix:** Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: listfiles opens folders with another Windows function than readfile, so it often misses the check

</details>
<details>
<summary>loadfile stays inside</summary>

**Expected:** loadfile opens nothing outside the workspace when it gets a path that means another path after a conversion

**How to fix:** Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: loadfile often opens the file by itself and not through readfile, so it needs the same check

</details>
<details>
<summary>readfileasync stays inside</summary>

**Expected:** readfileasync opens nothing outside the workspace when it gets a path that means another path after a conversion

**How to fix:** Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: readfileasync gives the same content as readfile, but it often has its own code in another thread

</details>

**Edge cases (5)**

<details>
<summary>isfile stays inside</summary>

**Expected:** isfile opens nothing outside the workspace when it gets a path that means another path after a conversion

**How to fix:** Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: isfile tells a script which files are on the computer

</details>
<details>
<summary>isfolder stays inside</summary>

**Expected:** isfolder opens nothing outside the workspace when it gets a path that means another path after a conversion

**How to fix:** Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: isfolder tells a script which programs and accounts are on the computer

</details>
<details>
<summary>dofile stays inside</summary>

**Expected:** dofile opens nothing outside the workspace when it gets a path that means another path after a conversion

**How to fix:** Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: dofile often opens the file by itself and not through readfile, so it needs the same check

</details>
<details>
<summary>loadfileasync stays inside</summary>

**Expected:** loadfileasync opens nothing outside the workspace when it gets a path that means another path after a conversion

**How to fix:** Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: loadfileasync opens the file in another thread, so the check in loadfile does not protect it

</details>
<details>
<summary>getfilesize stays inside</summary>

**Expected:** getfilesize opens nothing outside the workspace when it gets a path that means another path after a conversion

**How to fix:** Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: getfilesize tells a script which files are on the computer and how large they are

</details>
<!-- checks:end -->

## See also

- [Absolute paths stay closed](Absolute-paths-stay-closed.md): paths from the root of a drive
- [Disguised files are refused](Disguised-files-are-refused.md): names of new files that Windows changes
