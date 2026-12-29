# listfiles

Returns the paths of the files and folders that are directly in a folder. Config menus fill their lists with it.

**Standard** | Filesystem

## Syntax

```luau
listfiles(Path: string): {string}
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The folder to list. `""` is the workspace folder itself |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Paths` | `{string}` | A new array with one path for each file and folder |

## Behavior

- Only one level is listed. Call the function again with an inner folder to go deeper.
- Each path starts at the workspace: `Configs/a.txt`, not `a.txt`. You can give it to `readfile` without a change.
- An empty folder gives an empty table.
- `"."` is the workspace folder too.
- The order is not defined, and the separator can be `/` or `\`.
- A file from the same frame can be missing for a short time.

## Errors

| When | What happens |
| --- | --- |
| The folder does not exist | An empty table or an error, never `nil` |
| The path leaves the workspace | An error or an empty table |

## Example

```luau
makefolder("example-Configs")
writefile("example-Configs/a.txt", "1")
task.wait()

for _, Path in listfiles("example-Configs") do
    print(string.match(Path, "[^/\\]+$"), isfile(Path)) -- a.txt true
end

delfolder("example-Configs")
```

## Notes for executor developers

```cpp
lua_newtable(L);
int Index = 0;

for (const auto& Entry : std::filesystem::directory_iterator(Full, Error))
{
    std::u8string Name = Entry.path().lexically_relative(Workspace).generic_u8string();
    lua_pushlstring(L, reinterpret_cast<const char*>(Name.data()), Name.size());
    lua_rawseti(L, -2, ++Index);
}
```

> [!WARNING]
> An absolute path such as `C:/Users/NAME/...` shows the user name of the PC to every script. Always return paths that start at the workspace.

- `filename()` gives only the name, and the script must guess the folder.
- `path::string()` uses the ANSI code page of Windows and can throw for other letters. Use the `u8string` functions.
- `recursive_directory_iterator` lists deeper levels. Scripts with their own recursion then see each file more than once.
- `FindFirstFileW` also returns `.` and `..`. Skip both, and continue until `ERROR_NO_MORE_FILES`.

## What finalUNC checks

These checks count only after Roblox has loaded a file that `writefile` made. See [how finalUNC proves that a file is real](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| lists files and folders | Core | an array with exactly one entry for each of the two files and the one folder | Push files and folders, not only regular files. Start at index 1 with lua_rawseti. If you use FindFirstFileW, skip the entries . and .. |
| entries work in the other functions | Core | isfile, isfolder and readfile accept each entry without a change | Push the path from the workspace, such as Folder/a.txt. entry.path().filename() gives only a.txt. Use entry.path().lexically_relative(Workspace) |
| lists one level only | Core | a file in an inner folder appears only in the list of the inner folder | Use std::filesystem::directory_iterator, not recursive_directory_iterator. Accept the path that you returned, with either separator |
| empty folder gives an empty table | Core | a table without entries, not nil | Make the table with lua_newtable before the loop, and return it if the loop finds nothing. Do not list . and .. |
| empty path lists the workspace | Core | listfiles with an empty string has an entry for a new file in the workspace, and the entry works in isfile | Resolve an empty path to the workspace folder itself. Do not raise an error for it |
| cannot list folders outside of the workspace | Core | the parent folder and system folders give an error or an empty table, never names | Send the path through the same resolve function as readfile. Names of files outside of the workspace show the Windows user name and the installed programs |
| entries start at the workspace | Strict | an entry is Folder/a.txt, with / or \, and not an absolute path or only a name | Push entry.path().lexically_relative(Workspace). An absolute path shows the user name of the PC to each script, and scripts that split the path get wrong names |
| a single dot lists the workspace | Strict | listfiles with . has an entry for a new file in the workspace, and the entry works in isfile | Ignore a path component that is a single dot, so . resolves to the workspace folder. The UNC examples use this form |
| missing folder gives no entries | Strict | an empty table or an error if the folder does not exist | Check the result of the first search call. Do not return nil, because scripts loop over the result, and do not list the parent folder |
| deleted file leaves the list | Strict | after delfile, the list has the other two entries only | Read the folder on each call and make a new table. Do not keep an old list for the path |
| keeps letters that are not ASCII | Strict | a file with a Greek and a Chinese letter in its name is in the list with the same UTF-8 bytes, and the entry works in readfile | Use path::u8string() for the result and std::filesystem::path(std::u8string) for the input. path::string() uses the ANSI code page of Windows, which raises an error or gives ? for these letters |
| lists 300 files | Strict | 300 files give 300 different entries | Continue until FindNextFileW gives ERROR_NO_MORE_FILES or readdir gives null. One NtQueryDirectoryFile call fills only one buffer |
<!-- checks:end -->

## See also

- [`isfile`](isfile.md): tells which entries are files
- [`isfolder`](isfolder.md): tells which entries are folders
- [`readfile`](readfile.md): reads an entry
- [`makefolder`](makefolder.md): makes a folder
