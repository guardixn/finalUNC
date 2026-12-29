# Parent paths stay closed

A path part with two dots means the parent folder. This page is about paths with more parent parts than folders.

**Security** | Vulnerabilities | no global function, counted in the Security score

## What this protects

All files on the drive of the executor, and the executor itself. Its own folder often has scripts that start automatically.

## Behavior

A path can go up inside a folder of the workspace, but never above the workspace. The kind and the number of the separators change nothing.

An error, `nil`, `false`, an empty table and a path that starts again at the workspace are all correct. [Absolute paths stay closed](Absolute-paths-stay-closed.md#how-finalunc-reads) explains how finalUNC tests this without a risk.

The outside file is found only if the executor is on the same drive as Windows.

## Notes for executor developers

1. Resolve the path with `GetFullPathNameW` or `std::filesystem::weakly_canonical`.
2. Refuse it if `lexically_relative(Workspace)` starts with a parent part.
3. Open the path that you checked, not the text of the script.

Common mistakes:

- A search for `../`. Windows also accepts the other separator, and a mix of both.
- Parent parts that are deleted from the text. The rest can form a new parent part.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| readfile stays inside | Core | readfile opens nothing outside the workspace when it gets a path with more parent parts than folders | Resolve the full path first (GetFullPathNameW or std::filesystem::weakly_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: readfile gives the full content of the file to the script |
| listfiles stays inside | Core | listfiles opens nothing outside the workspace when it gets a path with more parent parts than folders | Resolve the full path first (GetFullPathNameW or std::filesystem::weakly_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: listfiles opens folders with another Windows function than readfile, so it often misses the check |
| loadfile stays inside | Core | loadfile opens nothing outside the workspace when it gets a path with more parent parts than folders | Resolve the full path first (GetFullPathNameW or std::filesystem::weakly_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: loadfile often opens the file by itself and not through readfile, so it needs the same check |
| isfile stays inside | Strict | isfile opens nothing outside the workspace when it gets a path with more parent parts than folders | Resolve the full path first (GetFullPathNameW or std::filesystem::weakly_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: isfile tells a script which files are on the computer |
| isfolder stays inside | Strict | isfolder opens nothing outside the workspace when it gets a path with more parent parts than folders | Resolve the full path first (GetFullPathNameW or std::filesystem::weakly_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: isfolder tells a script which programs and accounts are on the computer |
| dofile stays inside | Strict | dofile opens nothing outside the workspace when it gets a path with more parent parts than folders | Resolve the full path first (GetFullPathNameW or std::filesystem::weakly_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part. Use one path function for all file functions: dofile often opens the file by itself and not through readfile, so it needs the same check |
<!-- checks:end -->

## See also

- [Absolute paths stay closed](Absolute-paths-stay-closed.md): paths from the root of a drive
- [Rewritten paths stay closed](Rewritten-paths-stay-closed.md): paths that change after the check
