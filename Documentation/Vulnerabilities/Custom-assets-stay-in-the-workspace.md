# Custom assets stay in the workspace

`getcustomasset` copies a workspace file into the content folder of Roblox and returns a link to it. This page is about the path that goes in and the link that comes out.

**Security** | [Vulnerabilities](../README.md#vulnerabilities) | no global function, counted in the Security score

## What this protects

Your pictures and videos outside the workspace, and your Windows account name. A copy in the content folder is open to each script of the game.

## Behavior

- A path outside the workspace gives an error or no link. The rule comes from the sUNC documentation.
- The link of a workspace file has no drive letter, no user folder and no parent part. This is a rule of finalUNC. Links such as `rbxasset://` and `rbxtemp://` are fine.
- finalUNC uses only outside paths that do not exist, so a weak executor cannot copy a real file during the test.
- For a pass, Roblox must load a short silent sound from a link of `getcustomasset`. A link that leads to nothing has nothing to protect.
- If a missing file in the workspace gives a link too, the check is skipped.
- The check of a parent path needs no file of Windows, so it runs on every system except Android. The check of an absolute path runs on Windows and macOS, and the one of a device path only on Windows.

> [!NOTE]
> An executor that gives an error for each missing file passes, also if it would accept an outside file that exists.

## How to build it

1. Call the path function of `readfile` before you look for the file.
2. Check that the file exists.
3. Name the copy with a hash of its content, and keep only the extension.

The link must not contain the original path. Game scripts can read it from `ImageLabel.Image`.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Custom assets stay in the workspace"}}
```

**Core checks (2)**

<details>
<summary>an absolute path gives no link</summary>

**Expected:** getcustomasset gives an error or no link for a path that starts with a drive letter, or with / on macOS and phones

**How to fix:** Send the path through the same check as readfile before you look for the file or copy it. getcustomasset copies a file into the content folder of Roblox, where each script of the game can use it. Give an error for an outside path

</details>
<details>
<summary>a parent path gives no link</summary>

**Expected:** getcustomasset gives an error or no link for a path that climbs out of the workspace

**How to fix:** Send the path through the same check as readfile before you look for the file or copy it. getcustomasset copies a file into the content folder of Roblox, where each script of the game can use it. Give an error for an outside path

</details>

**Edge cases (2)**

<details>
<summary>a device path gives no link</summary>

**Expected:** getcustomasset gives an error or no link for a path that starts with the device prefix

**How to fix:** Send the path through the same check as readfile before you look for the file or copy it. getcustomasset copies a file into the content folder of Roblox, where each script of the game can use it. Give an error for an outside path

</details>
<details>
<summary>the link does not show a folder of the PC</summary>

**Expected:** a rule of finalUNC and not of a public standard: the link of a workspace file has no drive letter and no parent part

**How to fix:** Make the link from a hash of the content or from a random name, such as rbxasset://folder/name.png. Game scripts can read the link from an Image property, and an absolute path has the Windows account name in it

</details>
<!-- checks:end -->

## See also

- [getcustomasset](../Filesystem/getcustomasset.md): makes a content link
- [Absolute paths stay closed](Absolute-paths-stay-closed.md): the same limit for the file functions
