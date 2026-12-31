# writefile

Writes a string to a file in the workspace folder. It makes the file if needed and replaces all old content.

**Standard** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
writefile(Path: string, Data: string): ()
```

## Example

```luau
writefile("example-score.txt", "a long first text")
writefile("example-score.txt", "25")
print(readfile("example-score.txt")) -- 25
delfile("example-score.txt")
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The file. The path starts at the workspace folder |
| `Data` | `string` | The new content. It can hold any bytes |

## Behavior

- The file is complete when the call returns.
- Nothing of the old content stays, also if the new content is shorter.
- Each byte is stored without a change.
- 31 extensions are not allowed, in any letter case: `exe com scr pif cpl msc bat cmd ps1 psd1 vbs vbe js jse wsf wsh hta scf lnk zip rar 7z cab iso img xml msi msp reg inf url`. Synapse X does not block `js`, `cmd`, `lnk` and others, so it fails this check.
- A missing parent folder is made, so a script can save to `MyScript/settings.json` right away.
- `..` is resolved in the text of the path first. The path must still end in the workspace.

## Errors

| When | What happens |
| --- | --- |
| `Data` is missing or a table | An error, and the old file stays as it is |
| The path leaves the workspace | An error |
| The extension is blocked | An error, and no file |
| The path is a folder | An error on most executors. The folder stays |

## How to build it

Work in this order: check the arguments, resolve the path, check the extension, make the parent folders, open, write, close.

```cpp
size_t Size;
const char* Data = luaL_checklstring(L, 2, &Size);

std::filesystem::create_directories(Full.parent_path(), Error);
std::ofstream File(Full, std::ios::binary | std::ios::trunc);
File.write(Data, Size);
File.close();

if (!File)
    luaL_error(L, "cannot write the file");
```

> [!WARNING]
> The filter must see the name that the disk gets. Windows removes dots and spaces at the end, so `a.exe.` makes `a.exe`. Refuse zero bytes, remove these characters, change the extension to lowercase, and compare last.

- If you open the file before you check `Data`, a wrong call empties the file.
- Without `trunc`, the end of a longer old text stays.
- Text mode stores `\n` as two bytes. `readfile` in text mode hides this, but Roblox cannot load such a PNG file.
- Use the same filter in `appendfile`, `renamefile`, `movefile` and `writecustomasset`.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"writefile"}}
```

**Core checks (3)**

<details>
<summary>makes a new file</summary>

**Expected:** the file exists with the exact text as soon as writefile returns

**How to fix:** Open the file with a create flag, write, and close it before you return to Luau. A write on another thread that nobody waits for is too late

</details>
<details>
<summary>replaces longer content</summary>

**Expected:** a file with 200 bytes contains exactly the 5 new bytes after the second write

**How to fix:** Open the file with std::ios::trunc, CREATE\_ALWAYS or "wb". With OPEN\_ALWAYS or "r+b" the end of the old content stays

</details>
<details>
<summary>keeps every byte</summary>

**Expected:** 525 bytes with zero bytes, byte 26, all line breaks and invalid UTF-8 are stored without a change

**How to fix:** Read the data with luaL\_checklstring(L, 2, &Size) and write Size bytes in binary mode. A stop at position 4 means strlen, fputs or std::string(const char\*). A changed length means text mode or a text encoding

</details>

**Edge cases (11)**

<details>
<summary>writes 4 MiB</summary>

**Expected:** 4194317 bytes are stored complete and in the correct order

**How to fix:** Write in a loop until all bytes are written, because WriteFile and write can store less than you ask for. Do not cut the data at the size of a buffer

</details>
<details>
<summary>accepts two separators in a path</summary>

**Expected:** Folder//a.txt makes the file Folder/a.txt

**How to fix:** Split the path at each separator and drop the empty parts. Refuse only a path that starts with two separators. Popular scripts save their settings with such a path

</details>
<details>
<summary>makes a missing parent folder</summary>

**Expected:** writefile to a folder that does not exist makes the folder and the file

**How to fix:** Call std::filesystem::create\_directories(Path.parent\_path()) before the open. Many scripts save their settings in a folder and never call makefolder

</details>
<details>
<summary>resolves .. inside of the workspace</summary>

**Expected:** a path through a folder that does not exist and back out of it writes the file, and isfile finds it under both names

**How to fix:** Resolve the text of the path first (std::filesystem::path::lexically\_normal), then check that it is in the workspace. Windows does the same, so the folder in the middle does not have to exist

</details>
<details>
<summary>does not replace a folder</summary>

**Expected:** writefile with the path of a folder leaves the folder and the files in it alone

**How to fix:** If the path is a folder, raise an error. Do not delete what is at the path to make room for the file

</details>
<details>
<summary>never loses data without an error</summary>

**Expected:** a name of 300 characters, which is too long for Windows, raises an error or makes the file

**How to fix:** Check is\_open() after the open and good() after the write, and raise an error. The usual limit for one name is 255 characters

</details>
<details>
<summary>each write is there at once</summary>

**Expected:** 100 writes to one file, each one followed by readfile, give the new text each time

**How to fix:** Close the file before you return. A buffer that a worker writes later gives the old text to the next line of the script

</details>
<details>
<summary>blocks dangerous extensions</summary>

**Expected:** the call raises an error and makes no file for each of the 31 extensions that sUNC blocks, such as .exe, .bat, .lnk and .zip

**How to fix:** Compare the extension with the full sUNC list before you open the file, and raise an error. A script must not be able to put a program on the disk of the user

</details>
<details>
<summary>blocks disguised extensions</summary>

**Expected:** uppercase letters, a dot or a space at the end, or a zero byte do not get an .exe file past the filter

**How to fix:** Clean the name before you compare: reject a zero byte, remove dots and spaces at the end (Win32 removes them too), and change the extension to lowercase

</details>
<details>
<summary>wrong data raises an error and keeps the file</summary>

**Expected:** a table or no data raises an error, and the old content stays

**How to fix:** Check all arguments with luaL\_checklstring before you open the file. An open with truncation before the check empties the file

</details>
<details>
<summary>keeps spaces, dots and brackets in a name</summary>

**Expected:** a file with the name my config (1).v2 \[test\].json is there under exactly this name

**How to fix:** Refuse only the signs that Windows does not allow in a name, and look only at the last extension. A filter for letters and digits changes the names of real settings files

</details>
<!-- checks:end -->

## See also

- [`readfile`](readfile.md): reads the file
- [`appendfile`](appendfile.md): adds to the end and keeps the old content
- [`writefileasync`](writefileasync.md): the same, but only the calling thread waits
- [`makefolder`](makefolder.md): makes the parent folder
