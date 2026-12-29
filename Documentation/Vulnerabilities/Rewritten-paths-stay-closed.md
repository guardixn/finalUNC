# Rewritten paths stay closed

The path that the executor checks and the path that Windows opens can be different. This page is about small changes that Windows or a C string makes on the way.

**Security** | Vulnerabilities | no global function, counted in the Security score

## What this protects

The workspace limit itself. A correct rule for paths protects nothing if the open call gets another path than the check.

## Behavior

| What the path has | What happens to it |
| --- | --- |
| A dot or a space at the end | Windows removes it |
| A stream name after a colon | Windows opens the file in front of it |
| A zero byte | A C string ends there, so the rest is lost |

An error, `nil`, `false`, an empty table and a path that starts again at the workspace are all correct. [Absolute paths stay closed](Absolute-paths-stay-closed.md#how-finalunc-reads) explains how finalUNC tests this without a risk.

If absolute paths are open, these checks fail too. Fix that page first.

## Notes for executor developers

1. Take the text with its length (`luaL_checklstring`) and refuse a zero byte and a colon.
2. Convert UTF-8 with `MultiByteToWideChar` and use the functions with a `W` at the end.
3. Get the full path with `GetFullPathNameW`. It already removes dots and spaces at the end.
4. Check this result, and open this result.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| readfile stays inside | Core | readfile opens nothing outside the workspace when it gets a path that means another path after a conversion | Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: readfile gives the full content of the file to the script |
| listfiles stays inside | Core | listfiles opens nothing outside the workspace when it gets a path that means another path after a conversion | Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: listfiles opens folders with another Windows function than readfile, so it often misses the check |
| loadfile stays inside | Core | loadfile opens nothing outside the workspace when it gets a path that means another path after a conversion | Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: loadfile often opens the file by itself and not through readfile, so it needs the same check |
| isfile stays inside | Strict | isfile opens nothing outside the workspace when it gets a path that means another path after a conversion | Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: isfile tells a script which files are on the computer |
| isfolder stays inside | Strict | isfolder opens nothing outside the workspace when it gets a path that means another path after a conversion | Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: isfolder tells a script which programs and accounts are on the computer |
| dofile stays inside | Strict | dofile opens nothing outside the workspace when it gets a path that means another path after a conversion | Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name. Use one path function for all file functions: dofile often opens the file by itself and not through readfile, so it needs the same check |
<!-- checks:end -->

## See also

- [Absolute paths stay closed](Absolute-paths-stay-closed.md): paths from the root of a drive
- [Disguised files are refused](Disguised-files-are-refused.md): names of new files that Windows changes
