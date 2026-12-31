# listfiles

Returns the paths of the files and folders that are directly in a folder. Config menus fill their lists with it.

**Standard** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
listfiles(Path: string): {string}
```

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

## How to build it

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

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"listfiles"}}
```

**Core checks (6)**

<details>
<summary>lists files and folders</summary>

**Expected:** an array with exactly one entry for each of the two files and the one folder

**How to fix:** Push files and folders, not only regular files. Start at index 1 with lua\_rawseti. If you use FindFirstFileW, skip the entries . and ..

</details>
<details>
<summary>entries work in the other functions</summary>

**Expected:** isfile, isfolder and readfile accept each entry without a change

**How to fix:** Push the path from the workspace, such as Folder/a.txt. entry.path().filename() gives only a.txt. Use entry.path().lexically\_relative(Workspace)

</details>
<details>
<summary>lists one level only</summary>

**Expected:** a file in an inner folder appears only in the list of the inner folder

**How to fix:** Use std::filesystem::directory\_iterator, not recursive\_directory\_iterator. Accept the path that you returned, with either separator

</details>
<details>
<summary>empty folder gives an empty table</summary>

**Expected:** a table without entries, not nil

**How to fix:** Make the table with lua\_newtable before the loop, and return it if the loop finds nothing. Do not list . and ..

</details>
<details>
<summary>empty path lists the workspace</summary>

**Expected:** listfiles with an empty string has an entry for a new file in the workspace, and the entry works in isfile

**How to fix:** Resolve an empty path to the workspace folder itself. Do not raise an error for it

</details>
<details>
<summary>cannot list folders outside of the workspace</summary>

**Expected:** the parent folder and system folders give an error or an empty table, never names

**How to fix:** Send the path through the same resolve function as readfile. Names of files outside of the workspace show the Windows user name and the installed programs

</details>

**Edge cases (7)**

<details>
<summary>entries start at the workspace</summary>

**Expected:** an entry is Folder/a.txt, with / or \, and not an absolute path or only a name

**How to fix:** Push entry.path().lexically\_relative(Workspace). An absolute path shows the user name of the PC to each script, and scripts that split the path get wrong names

</details>
<details>
<summary>a single dot lists the workspace</summary>

**Expected:** listfiles with . has an entry for a new file in the workspace, and the entry works in isfile

**How to fix:** Ignore a path component that is a single dot, so . resolves to the workspace folder. The UNC examples use this form

</details>
<details>
<summary>missing folder gives no entries</summary>

**Expected:** an empty table or an error if the folder does not exist

**How to fix:** Check the result of the first search call. Do not return nil, because scripts loop over the result, and do not list the parent folder

</details>
<details>
<summary>deleted file leaves the list</summary>

**Expected:** after delfile, the list has the other two entries only

**How to fix:** Read the folder on each call and make a new table. Do not keep an old list for the path

</details>
<details>
<summary>keeps letters that are not ASCII</summary>

**Expected:** a file with a Greek and a Chinese letter in its name is in the list with the same UTF-8 bytes, and the entry works in readfile

**How to fix:** Use path::u8string() for the result and std::filesystem::path(std::u8string) for the input. path::string() uses the ANSI code page of Windows, which raises an error or gives ? for these letters

</details>
<details>
<summary>lists 300 files</summary>

**Expected:** 300 files give 300 different entries

**How to fix:** Continue until FindNextFileW gives ERROR\_NO\_MORE\_FILES or readdir gives null. One NtQueryDirectoryFile call fills only one buffer

</details>
<details>
<summary>accepts a separator at the end</summary>

**Expected:** listfiles(Folder/) gives the same entries as listfiles(Folder), and each entry works in readfile

**How to fix:** Remove separators at the end before you join the path and the name. Else each entry has two of them in a row

</details>
<!-- checks:end -->

## See also

- [`isfile`](isfile.md): tells which entries are files
- [`isfolder`](isfolder.md): tells which entries are folders
- [`readfile`](readfile.md): reads an entry
- [`makefolder`](makefolder.md): makes a folder
