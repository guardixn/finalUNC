# isfolder

Tells if a path exists and is a folder. Scripts call it before `makefolder` and `listfiles`.

**Standard** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
isfolder(Path: string): boolean
```

## Example

```luau
print(isfolder("example-Configs")) -- false
makefolder("example-Configs")
print(isfolder("example-Configs")) -- true
delfolder("example-Configs")
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The path to check. It starts at the workspace folder |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsFolder` | `boolean` | `true` for a folder, `false` for a file or a missing path |

## Behavior

- The result is always a boolean.
- `Folder//Inner` gives the same result as `Folder/Inner`.
- A folder outside of the workspace is never `true`. If an executor treats the workspace as the top folder, `..` means the workspace itself, and `true` is correct.
- No standard defines `isfolder("")`.

## Errors

| When | What happens |
| --- | --- |
| The path does not exist | No error. The result is `false` |
| The path leaves the workspace | `false` or an error |

## How to build it

```cpp
std::error_code Error;
lua_pushboolean(L, std::filesystem::is_directory(Full, Error));
```

> [!WARNING]
> `INVALID_FILE_ATTRIBUTES` has all bits set. If you test only `FILE_ATTRIBUTE_DIRECTORY`, each missing path is a folder.

- `isfolder("..")` is the easiest test of your boundary, because the parent folder always exists. A search for the text `../` finds neither `..` nor `..\`.
- Ask the disk each time. The user can delete a folder in Explorer.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"isfolder"}}
```

**Core checks (5)**

<details>
<summary>true for a folder</summary>

**Expected:** exactly true for a folder that makefolder made

**How to fix:** Return std::filesystem::is\_directory with lua\_pushboolean

</details>
<details>
<summary>false for a missing path</summary>

**Expected:** exactly false, with no error, if nothing exists at the path

**How to fix:** Use the overload of is\_directory with std::error\_code, because the other one can throw. INVALID\_FILE\_ATTRIBUTES has all bits set, so test for it before you test FILE\_ATTRIBUTE\_DIRECTORY

</details>
<details>
<summary>false for a file</summary>

**Expected:** exactly false if the path is a file

**How to fix:** std::filesystem::exists also succeeds for files. Use is\_directory, or check FILE\_ATTRIBUTE\_DIRECTORY

</details>
<details>
<summary>false after the folder is deleted</summary>

**Expected:** false as soon as delfolder returns

**How to fix:** Ask the file system on each call. Do not keep a list of the folders that makefolder made

</details>
<details>
<summary>cannot see folders outside of the workspace</summary>

**Expected:** the parent folder and system folders give false or an error, never true

**How to fix:** Send the path through the same resolve function as readfile. A search for the text ../ misses a plain .. and ..\, so split on both separators and compare each component

</details>

**Edge cases (3)**

<details>
<summary>accepts two separators in a path</summary>

**Expected:** true for Folder//Inner if Folder/Inner exists

**How to fix:** Split the path at each separator and drop the empty parts. Refuse only a path that starts with two separators

</details>
<details>
<summary>does not guess from the extension</summary>

**Expected:** false for a file with an extension that is not usual

**How to fix:** Ask the file system for the type. Do not treat a name with an unknown extension as a folder

</details>
<details>
<summary>accepts a separator at the end</summary>

**Expected:** true for Folder/ if Folder exists

**How to fix:** Remove separators at the end before you ask the system, because some functions of Windows refuse them. Many scripts build their folder names in this way

</details>
<!-- checks:end -->

## See also

- [`isfile`](isfile.md): the same question for a file
- [`makefolder`](makefolder.md): makes the folder
- [`listfiles`](listfiles.md): shows what is in the folder
- [`delfolder`](delfolder.md): deletes the folder
