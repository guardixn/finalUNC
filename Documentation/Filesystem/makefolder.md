# makefolder

Makes a folder in the workspace folder. If the folder exists, nothing changes.

**Standard** | Filesystem

## Syntax

```luau
makefolder(Path: string): ()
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

## Example

```luau
makefolder("example-Hub")
makefolder("example-Hub/Configs")
makefolder("example-Hub")
print(isfolder("example-Hub/Configs")) -- true
delfolder("example-Hub")
```

## Notes for executor developers

Call `std::filesystem::create_directories(Full, Error)`. It makes all missing levels.

> [!NOTE]
> `create_directories` returns `false` if the folder exists. That is not a failure. Look at the error code.

- `CreateDirectoryW` and `mkdir` make one level. `ERROR_ALREADY_EXISTS` and `EEXIST` are correct if the path is a folder.
- If you do not make missing parents, raise an error. Without it, the next `writefile` fails far away from the cause.

## What finalUNC checks

These checks count only after Roblox has loaded a file that `writefile` made. See [how finalUNC proves that a file is real](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| makes a folder | Core | isfolder gives true and isfile gives false as soon as makefolder returns | Call std::filesystem::create_directories on the resolved path, and check the error code. An empty file is not a folder |
| makes a folder in a folder | Core | Folder/Inner exists, and a file can be written in it | Treat / as a separator on every system. Do not replace it with another character or use only the last part of the path |
| accepts two separators in a path | Strict | Folder//Inner makes the folder Folder/Inner | Split the path at each separator and drop the empty parts. Refuse only a path that starts with two separators |
| existing folder keeps its files | Strict | a second makefolder raises no error and changes nothing | Treat ERROR_ALREADY_EXISTS and EEXIST as success if the path is a folder. Do not delete the folder and make it again |
| missing parents are made or raise an error | Strict | makefolder with three missing levels makes all of them, or raises an error | CreateDirectoryW and mkdir make only one level. Use create_directories, or raise an error if the result is false |
| does not replace a file | Strict | makefolder with the path of a file keeps the file and its content | If a file is at the path, raise an error. Do not delete the file to make room for the folder |
<!-- checks:end -->

## See also

- [`isfolder`](isfolder.md): asks if the folder is there
- [`delfolder`](delfolder.md): deletes the folder
- [`listfiles`](listfiles.md): shows what is in the folder
- [`writefile`](writefile.md): makes a file in the folder
