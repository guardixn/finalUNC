# writecustomasset

Writes data to a file and returns a content ID for it in one call. It saves a step after a download of an image or a sound.

**Optional** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
writecustomasset(Path: string, Data: string): string
```

## Example

```luau
local Hex = "89504e470d0a1a0a0000000d4948445200000008000000080806000000c40fbe8b"
    .. "000000124944415478da63f8cfc0f01f1f6618190a00c2d77f81d50332fd0000000049454e44ae426082"
local Image = string.gsub(Hex, "%x%x", function(Pair)
    return string.char(tonumber(Pair, 16))
end)

local Id = writecustomasset("example-icon.png", Image)

print(string.match(Id, "^rbx%a+://")) -- rbxasset://

if isfile("example-icon.png") then
    delfile("example-icon.png")
end
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The file to write. The path starts at the workspace folder |
| `Data` | `string` | The bytes of the image, sound or other asset |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Id` | `string` | A content ID, the same kind that `getcustomasset` returns |

## Behavior

- The result is the same as `writefile(Path, Data)` and then `getcustomasset(Path)`.
- Two assets with different content have different IDs.
- Kawaii keeps the file in the workspace. Other executors do not say where it is, so check `isfile(Path)` if you need it later.

## Errors

| When | What happens |
| --- | --- |
| `Data` is missing or a table | An error |
| The path leaves the workspace | An error |

## How to build it

Call your own `writefile` and `getcustomasset` code.

> [!TIP]
> A separate copy of that code usually forgets the path check, the extension filter or the binary mode. With shared code, all three are there.

- Check both arguments before you make the file.
- Take the size from `luaL_checklstring`, because a PNG file has zero bytes near its start.
- Close the file before you return the ID. Roblox can open it at once.

## What finalUNC checks

The sound check works as on the page of [`getcustomasset`](getcustomasset.md#what-finalunc-checks): Roblox must read the random lengths of three sounds that finalUNC made just now.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"writecustomasset"}}
```

**Core checks (4)**

<details>
<summary>returns a content ID</summary>

**Expected:** a string that starts with rbxasset:// or rbxtemp:// and has more text after it

**How to fix:** After the write, do the same as getcustomasset: copy the bytes to the content folder and return the rbxasset:// address

</details>
<details>
<summary>Roblox loads the image</summary>

**Expected:** IsLoaded becomes true for an ImageLabel on the screen with the returned ID

**How to fix:** Write all bytes in binary mode and close the file before you return the ID. The data has zero bytes, so use its size and not strlen

</details>
<details>
<summary>Roblox reads the sound in the file</summary>

**Expected:** TimeLength of a Sound with the returned ID is the length of a sound that finalUNC made just now, with a random length

**How to fix:** Return the address of the file that you wrote just now. The ID of another file gives another length, and 0 means that Roblox found no sound

</details>
<details>
<summary>two images get two IDs</summary>

**Expected:** two paths with different content give two different content IDs

**How to fix:** Make the name of the asset from a hash of the bytes or from the full path. With one fixed name, the second image replaces the first

</details>

**Edge cases (2)**

<details>
<summary>file in the workspace has the newest bytes</summary>

**Expected:** if the file is in the workspace, it has exactly the data of the last call

**How to fix:** Use the code of writefile: truncate the file, write the data in binary mode, then make the copy for Roblox

</details>
<details>
<summary>missing data raises an error</summary>

**Expected:** a call with only a path raises an error

**How to fix:** Check the second argument with luaL\_checklstring(L, 2, &Size) before you make the file

</details>
<!-- checks:end -->

## See also

- [`getcustomasset`](getcustomasset.md): gives the ID for a file that exists
- [`writefile`](writefile.md): writes a file without an ID
- [`request`](../Network/request.md): downloads the bytes
