# makefolder

Makes a folder in the workspace folder. If the folder exists, nothing changes.

**Standard** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
makefolder(Path: string): ()
```

## Example

```luau
makefolder("example-Hub")
makefolder("example-Hub/Configs")
makefolder("example-Hub")
print(isfolder("example-Hub/Configs")) -- true
delfolder("example-Hub")
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The folder to make. The path starts at the workspace folder |

## Returns

Nothing. Some old executors returned a boolean, so do not use the result.

## Behavior

- The folder exists when the call returns.
- A second call raises no error, and the files in the folder stay.
- `Folder//Inner` makes the same folder as `Folder/Inner`.
- If a file is at the path, the file stays.
- If more than one level is missing, some executors make all levels and others raise an error. Make one level at a time to be safe.

## Errors

| When | What happens |
| --- | --- |
| The path leaves the workspace | An error |
| A parent folder is missing, or a file is at the path | An error on some executors |

## How to build it

Call `std::filesystem::create_directories(Full, Error)`. It makes all missing levels.

> [!NOTE]
> `create_directories` returns `false` if the folder exists. That is not a failure. Look at the error code.

- `CreateDirectoryW` and `mkdir` make one level. `ERROR_ALREADY_EXISTS` and `EEXIST` are correct if the path is a folder.
- If you do not make missing parents, raise an error. Without it, the next `writefile` fails far away from the cause.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"makefolder"}}
```

**Core checks (2)**

<details>
<summary>makes a folder</summary>

**Expected:** isfolder gives true and isfile gives false as soon as makefolder returns

**How to fix:** Call std::filesystem::create\_directories on the resolved path, and check the error code. An empty file is not a folder

</details>
<details>
<summary>makes a folder in a folder</summary>

**Expected:** Folder/Inner exists, and a file can be written in it

**How to fix:** Treat / as a separator on every system. Do not replace it with another character or use only the last part of the path

</details>

**Edge cases (4)**

<details>
<summary>accepts two separators in a path</summary>

**Expected:** Folder//Inner makes the folder Folder/Inner

**How to fix:** Split the path at each separator and drop the empty parts. Refuse only a path that starts with two separators

</details>
<details>
<summary>existing folder keeps its files</summary>

**Expected:** a second makefolder raises no error and changes nothing

**How to fix:** Treat ERROR\_ALREADY\_EXISTS and EEXIST as success if the path is a folder. Do not delete the folder and make it again

</details>
<details>
<summary>missing parents are made or raise an error</summary>

**Expected:** makefolder with three missing levels makes all of them, or raises an error

**How to fix:** CreateDirectoryW and mkdir make only one level. Use create\_directories, or raise an error if the result is false

</details>
<details>
<summary>does not replace a file</summary>

**Expected:** makefolder with the path of a file keeps the file and its content

**How to fix:** If a file is at the path, raise an error. Do not delete the file to make room for the folder

</details>
<!-- checks:end -->

## See also

- [`isfolder`](isfolder.md): asks if the folder is there
- [`delfolder`](delfolder.md): deletes the folder
- [`listfiles`](listfiles.md): shows what is in the folder
- [`writefile`](writefile.md): makes a file in the folder
