# saveinstance

Writes an instance and all its descendants to a Roblox model file in the workspace folder. Use it to open a part of a game in Studio.

**Extended** | [Scripts](../README.md#scripts) | Also named `SaveInstance`, `save_instance`, `synsaveinstance`

## Syntax

```luau
saveinstance(Root: Instance, Options: any?): string?
```

## Example

```luau
local Folder = Instance.new("Folder")

Folder.Name = "Saved"

if SaveInstanceOptions then
    local Options = SaveInstanceOptions.new()

    Options.FilePath = "saved-folder"
    saveinstance(Folder, Options)
else
    saveinstance(Folder, {
        FileName = "saved-folder"
    })
end

task.wait(1)

for _, Path in listfiles("") do
    if string.find(Path, "saved-folder", 1, true) then
        print("saved") -- saved
    end
end
```

finalUNC saves one small tree of 12 instances, loads the file with `game:GetObjects` and compares each value. The second file holds modules, to look for their source. It skips the check if the workspace folder has Roblox files, because an executor that ignores the name could replace one of them.

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Root` | `Instance` | The top of the tree. `game` saves the complete place |
| `Options` | `any?` | A `SaveInstanceOptions` object or a plain table, depending on the executor |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string?` | Real returns the path of the file. Most executors return nothing |

## Behavior

| Option | Where | Meaning |
| --- | --- | --- |
| `FilePath` | Both kinds of options | The name or path of the new file |
| `FileName` | A plain table | The same in other executors |
| `DecompileScripts` | `SaveInstanceOptions` | Stores the source of scripts |
| `Decompile` | A plain table | The same in other executors |

- Madium takes the path as an extra argument: `saveinstance(Root, Path, Options)`. finalUNC accepts this form too. Synapse X takes only the options and saves the whole game, so the checks are skipped there.
- The file is binary (`.rbxm`) or XML (`.rbxmx`). The executor adds the extension if the name has none.
- The file holds the class, the name, the properties, the attributes and the tags of each instance, and the references between them.
- The file can appear a short time after the call returns.
- The call does not change the instances.
- Some executors download a public Luau script for the first call. This call then needs a connection and more time.
- A second call with the same name can replace the first file.

## Errors

| When | What happens |
| --- | --- |
| The options have the wrong type | An error in executors that accept only `SaveInstanceOptions` |

## How to build it

1. Walk the live tree from argument 1 and give each instance a number, the referent.
2. Write the properties that the engine marks as serialized. `AttributesSerialize` and `Tags` are among them, although scripts cannot read them.
3. Write a property that points to an instance as the referent of its target.
4. For scripts, call `decompile` if the options ask for it, and write the text as `Source`.
5. Write the file in one step, under the name from the options, inside the workspace folder.

> [!TIP]
> The engine has its own serializer for binary files. If you use it, you get all property types and the correct format without work.

> [!WARNING]
> In XML, write `<`, `>` and `&` as entities in names and values. One wrong character makes the whole file useless.

- A binary file starts with `<roblox!`. An XML file starts with `<roblox` and a space. Both end with `</roblox>`, and in a binary file this text is in the last chunk, without compression.
- Integers in a binary file use the zigzag form, and floats store their sign in the last bit. A normal value looks correct, and only negative numbers are wrong.
- Write doubles with 17 digits in XML. With fewer, `0.1` comes back as another number.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"saveinstance"}}
```

**Core checks (3)**

<details>
<summary>writes a Roblox file</summary>

**Expected:** after the call there is a new, small file that starts with the header of a Roblox model

**How to fix:** Write the instance from argument 1 to the workspace folder, under the name from FilePath or FileName. A binary file starts with \<roblox! and an XML file starts with \<roblox and a space. Create the file before the call returns, or a short time after it

</details>
<details>
<summary>saves the root and its descendants</summary>

**Expected:** the file contains the name of each of the 12 instances

**How to fix:** Walk the live tree from argument 1 and write each descendant. Do not read a cached tree, because new instances are not in it

</details>
<details>
<summary>saves the value of a property</summary>

**Expected:** the file contains the random word that a StringValue holds

**How to fix:** Write each property that the engine saves with its current value, not only the names of the instances. The property descriptors of the class say which ones these are

</details>

**Edge cases (9)**

<details>
<summary>saves only the given tree</summary>

**Expected:** an instance next to the root is not in the file, and a binary header counts exactly 12 instances

**How to fix:** Use argument 1 as the root. Do not save the whole game when the caller gives one instance

</details>
<details>
<summary>ends the file correctly</summary>

**Expected:** the last bytes of the file are \</roblox\>, in a binary file too

**How to fix:** A binary file ends with an END chunk that is not compressed and holds the 9 bytes \</roblox\>. If the text is missing, the file was cut: write all bytes and close the file

</details>
<details>
<summary>uses the name from the options</summary>

**Expected:** the name of the new file starts with the name from FilePath or FileName

**How to fix:** Read FilePath or FileName from argument 2. You can add an extension, but do not replace the name

</details>
<details>
<summary>the file loads as the same tree</summary>

**Expected:** game:GetObjects gives a Folder with the same name, and each descendant has its class and its parent

**How to fix:** Write one Item (XML) or one entry in INST and PRNT (binary) for each instance, with the parent that it has in the game. A wrong delta in the referents of PRNT puts instances under the wrong parent

</details>
<details>
<summary>keeps the property values</summary>

**Expected:** 15 properties of 10 types have the same value after the load, such as -4217, 0.1, a color, a material and a text with \< \> & and quotes

**How to fix:** The message names the property. Write doubles with 17 digits, colors of parts as Color3uint8, and \< \> & in XML as entities. In a binary file, integers use the zigzag form and floats store the sign in the last bit

</details>
<details>
<summary>keeps references between instances</summary>

**Expected:** ObjectValue.Value and Model.PrimaryPart point to the loaded Part, not to nil and not to the old Part

**How to fix:** Give each instance a referent and write the referent of the target as the value. Collect all instances before you write the first property, because a target can come later in the tree

</details>
<details>
<summary>keeps attributes and tags</summary>

**Expected:** the loaded root has the attributes Text, Number and Flag with their values, and its tag

**How to fix:** They are not normal properties. Save the hidden properties AttributesSerialize and Tags of each instance

</details>
<details>
<summary>stores the source of scripts</summary>

**Expected:** with decompilation on, the file contains the names, texts and numbers of the saved modules

**How to fix:** If DecompileScripts, or Decompile in a plain table, is true, call decompile for each script and write the text as its Source property. Wait for all texts before you write the file

</details>
<details>
<summary>does not change the instances</summary>

**Expected:** the saved tree keeps its parent, its names, its number of descendants and its property values

**How to fix:** Only read the tree. If you move or rename instances to save them, work on a clone

</details>
<!-- checks:end -->

## See also

- [`saveplace`](saveplace.md): saves the whole place
- [`SaveInstanceOptions.new`](SaveInstanceOptions.new.md): makes the options
- [`decompile`](decompile.md): gives the source of scripts
- [`game.GetObjects`](game.GetObjects.md): loads the file again
