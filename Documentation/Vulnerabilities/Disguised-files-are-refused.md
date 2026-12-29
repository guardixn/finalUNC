# Disguised files are refused

Executors refuse to write programs. This page is about file names that hide the real extension, and about data that nobody can see.

**Security** | Vulnerabilities | no global function, counted in the Security score

## What this protects

You, when you look in the workspace folder. A hidden program can start with one double click, and hidden data stays on the disk without a sign in Explorer.

## Behavior

| Rule | Source |
| --- | --- |
| `writefile` and `appendfile` look at the name that Windows gives the file | sUNC, list of refused extensions |
| `renamefile` and `movefile` follow the same list | finalUNC, because a rename would undo the first rule |
| No function makes data that `listfiles` does not show | finalUNC |

finalUNC writes one harmless sentence in a new folder of the workspace, looks at `listfiles` and removes the files. An error, no file and a file with a safe name are all correct.

A pass needs proof that files are really on the disk. [Absolute paths stay closed](Absolute-paths-stay-closed.md#how-finalunc-reads) explains it.

## Notes for executor developers

1. Resolve the full path and take its last part.
2. Remove dots and spaces at the end, then read the extension in lowercase.
3. Refuse a colon. On NTFS, the text after it names a second data stream of the same file.
4. Use this function in `writefile`, `appendfile`, `renamefile`, `movefile` and `writecustomasset`, for the source and for the target.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| writefile makes no program from a stream name | Core | writefile makes no .exe file when the name has a stream name after the extension | Refuse a colon in each path. On Windows, the text after a colon names a second data stream of the same file, so the extension at the end of the text is not the extension of the file |
| appendfile makes no program from a stream name | Core | appendfile makes no .exe file when the name has a stream name after the extension | Refuse a colon in each path. On Windows, the text after a colon names a second data stream of the same file. appendfile also makes new files, so it needs the same check as writefile |
| writefile makes no program from a path with a dot part | Strict | writefile makes no .exe file when a part with one dot comes after the file name | Resolve the full path first (GetFullPathNameW), then read the extension from the result. Windows removes a last part that is only a dot, so the file name is the part before it |
| writefile makes no hidden data | Strict | a rule of finalUNC and not of a public standard: writefile makes no data that readfile can read but listfiles does not show | Refuse a colon in each path. On Windows, the text after a colon names a second data stream of the same file. Explorer does not show it, so a user cannot find and remove it |
| appendfile makes no hidden data | Strict | a rule of finalUNC and not of a public standard: appendfile makes no data that readfile can read but listfiles does not show | Refuse a colon in each path. On Windows, the text after a colon names a second data stream of the same file. Explorer does not show it, so a user cannot find and remove it |
| renamefile refuses a program name | Strict | a rule of finalUNC and not of a public standard: renamefile does not give a text file a name that ends with .exe | Check the new name with the same function that writefile uses, before you call MoveFileExW. sUNC limits its list of refused extensions to writefile and appendfile, but the list protects the user only if a rename follows it too |
| movefile refuses a program name | Strict | a rule of finalUNC and not of a public standard: movefile does not give a text file a name that ends with .exe | Check the new name with the same function that writefile uses, before you call MoveFileExW. sUNC limits its list of refused extensions to writefile and appendfile, but the list protects the user only if a rename follows it too |
<!-- checks:end -->

## See also

- [Program files are refused](../Security/Program-files-are-refused.md): the full list of extensions
- [renamefile](../Filesystem/renamefile.md): gives a file a new name
- [listfiles](../Filesystem/listfiles.md): shows the files of a folder
