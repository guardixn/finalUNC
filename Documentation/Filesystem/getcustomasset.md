# getcustomasset

Gives a content ID for a file in the workspace folder. Use the ID in a property such as `ImageLabel.Image` or `Sound.SoundId`.

**Standard** | Filesystem | Alias: `getsynasset`

## Syntax

```luau
getcustomasset(Path: string): string
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The file. The path starts at the workspace folder |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Id` | `string` | A content ID that starts with `rbxasset://`. Some executors use `rbxtemp://` |

## Behavior

- Roblox can load the file through the ID, if it supports the format, such as PNG, JPG, OGG or MP3.
- The file in the workspace stays. The executor makes a copy for Roblox.
- Files with different content have different IDs, also if they have the same name in different folders.
- The ID works only on this PC and in this session, so do not save it.
- If you change the file, some executors return the same ID again, and Roblox can show the old image. Use a new file name.

## Errors

| When | What happens |
| --- | --- |
| The file does not exist | An error on most executors, never a content ID |
| The path leaves the workspace | An error |

## Example

```luau
local Hex = "89504e470d0a1a0a0000000d4948445200000008000000080806000000c40fbe8b"
    .. "000000124944415478da63f8cfc0f01f1f6618190a00c2d77f81d50332fd0000000049454e44ae426082"
local Image = string.gsub(Hex, "%x%x", function(Pair)
    return string.char(tonumber(Pair, 16))
end)

writefile("example-icon.png", Image)
print(string.match(getcustomasset("example-icon.png"), "^rbx%a+://")) -- rbxasset://
delfile("example-icon.png")
```

## Notes for executor developers

1. Read the file with the code of `readfile`.
2. Make a name from a hash of the bytes, plus the extension.
3. Write the bytes in binary mode to a folder of your own in the content folder of the Roblox version that runs, and close the file.
4. Return `rbxasset://<folder>/<hash>.<extension>`, with `/` as the separator.

> [!WARNING]
> Do not name the copy after the file name alone. Two scripts that both have an `icon.png` then replace the image of each other.

- Text mode breaks each PNG file. Its first bytes are `89 50 4E 47 0D 0A 1A 0A`, made to find exactly this mistake.
- An ID for a missing file shows an empty image, and the script cannot find the reason.
- Remove old copies when Roblox starts.

## What finalUNC checks

finalUNC writes three silent MP3 files with random lengths, gives each ID to a `Sound` and compares `TimeLength` with the length. Only the right file gives the right number. If the MP3 files fail, WAV files get a second try.

First, finalUNC loads `rbxasset://textures/face.png` and `rbxasset://sounds/action_jump.mp3`, two files of Roblox itself. If they do not load, this client cannot show if another file loads, and the checks for images and sounds are skipped.

The sounds are also the proof for the other file functions. A script cannot see if a file is on the disk or only in a table of the executor, but Roblox loads it only from the disk. If Roblox does not load it, all checks of these functions are skipped, and the result of `getcustomasset` shows the reason.

Without `getcustomasset` or without sounds, there is a second proof: `readfile` is a C function, raises an error for a missing file two times, and then reads the random text that `writefile` stored.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns a new string | Core | a string that is not empty and is not the path of the file | Copy the file to the content folder of Roblox and return its rbxasset:// address. Roblox cannot load a workspace path |
| Roblox loads the image | Core | IsLoaded becomes true for an ImageLabel on the screen with the returned ID | Copy the file before you return, in binary mode, to the content folder of the Roblox version that runs. A PNG file has the bytes 13 10 26 10 at its start, so text mode breaks it |
| Roblox reads the sound in the file | Core | TimeLength of a Sound with the returned ID is the length of a sound that finalUNC made just now, with a random length | Copy the bytes of this file and return the address of this copy. The ID of another file gives another length, and 0 means that Roblox found no sound |
| source file stays | Core | the file in the workspace still has the same bytes after the call | Copy the file. Do not move it to the content folder |
| two images get two IDs | Core | two files with different content give two different content IDs | Make the name of the copy from a hash of the bytes or from the full path. With one fixed name, the second image replaces the first |
| files with the same name stay apart | Strict | three different images with the same file name in three folders give three different IDs | Do not name the copy after the file name alone, because the second image then replaces the first in each script that shows it. Use a hash of the bytes, or keep the folders in the name |
| ID has a scheme that Roblox knows | Strict | the ID starts with rbxasset:// or rbxtemp:// and has more text after it | Return rbxasset:// plus the path of the copy from the content folder, with / as the separator. Do not return file:// or a disk path |
| file in a folder works | Strict | Folder/image.png gives a content ID too | If the name of the copy contains the path, replace the separators or make the folders in the content folder first |
| missing file gives no ID | Strict | an error, or a result that is not a content ID, if the file does not exist | Check that the file exists and that the copy worked, and raise an error if not. An ID for nothing shows an empty image, and the script cannot see why |
<!-- checks:end -->

## See also

- [`writecustomasset`](writecustomasset.md): writes the file and gives the ID in one call
- [`writefile`](writefile.md): makes the file
- [`game.GetObjects`](../Scripts/game.GetObjects.md): loads a model from the ID
