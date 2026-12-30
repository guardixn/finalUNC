# Private paths stay hidden

Errors and names can contain the full path of a file. This page is about what a script can learn from them.

**Security** | [Vulnerabilities](../README.md#vulnerabilities) | no global function, counted in the Security score

## What this protects

Your name. The path of the executor often has the Windows account name in it, and many people use their real name there.

## Behavior

- An error can contain the path that the script gave, but not the full path on the PC.
- The same is true for the chunk name of a loaded file, because each error in that file shows it.
- `listfiles` returns paths that start at the workspace. This rule comes from the sUNC documentation, the other two are rules of finalUNC.
- finalUNC causes simple errors, such as a file that does not exist, and looks for a drive letter or a user folder in the text. The report shows only yes or no.
- A pass needs proof that files are really on the disk. [Absolute paths stay closed](Absolute-paths-stay-closed.md#how-finalunc-reads) explains it.

## How to build it

1. Use the overloads of `std::filesystem` with `std::error_code`, which raise no exception.
2. Build your own error from `code().message()` and the path of the script. `filesystem_error::what()` has the full path in it.
3. Give `luau_load` a chunk name with the path of the script, such as `@folder/file.lua`.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Private paths stay hidden"}}
```

**Core checks (1)**

<details>
<summary>the paths from listfiles show no private path</summary>

**Expected:** the paths that listfiles returns start at the workspace and do not contain a folder of the PC

**How to fix:** Push entry.path().lexically\_relative(Workspace). An absolute path has a folder of the PC in it, and often the Windows account name

</details>

**Edge cases (7)**

<details>
<summary>the error of readfile shows no private path</summary>

**Expected:** a rule of finalUNC and not of a public standard: the error of readfile for a file that does not exist does not contain a folder of the PC

**How to fix:** Put only the path that the script gave into the error text. what() of std::filesystem::filesystem\_error has the full path in it, so use code().message() and the path of the script. The full path often has the Windows account name in it, and the error of readfile goes to the script

</details>
<details>
<summary>the error of loadfile shows no private path</summary>

**Expected:** a rule of finalUNC and not of a public standard: the error of loadfile for a file that does not exist does not contain a folder of the PC

**How to fix:** Put only the path that the script gave into the error text. what() of std::filesystem::filesystem\_error has the full path in it, so use code().message() and the path of the script. The full path often has the Windows account name in it, and the error of loadfile goes to the script

</details>
<details>
<summary>the error of listfiles shows no private path</summary>

**Expected:** a rule of finalUNC and not of a public standard: the error of listfiles for a folder that does not exist does not contain a folder of the PC

**How to fix:** Put only the path that the script gave into the error text. what() of std::filesystem::filesystem\_error has the full path in it, so use code().message() and the path of the script. The full path often has the Windows account name in it, and the error of listfiles goes to the script

</details>
<details>
<summary>the error of getcustomasset shows no private path</summary>

**Expected:** a rule of finalUNC and not of a public standard: the error of getcustomasset for a file that does not exist does not contain a folder of the PC

**How to fix:** Put only the path that the script gave into the error text. what() of std::filesystem::filesystem\_error has the full path in it, so use code().message() and the path of the script. The full path often has the Windows account name in it, and the error of getcustomasset goes to the script

</details>
<details>
<summary>the error of writefile shows no private path</summary>

**Expected:** a rule of finalUNC and not of a public standard: the error of writefile for a path that is a folder does not contain a folder of the PC

**How to fix:** Put only the path that the script gave into the error text. what() of std::filesystem::filesystem\_error has the full path in it, so use code().message() and the path of the script. The full path often has the Windows account name in it, and the error of writefile goes to the script

</details>
<details>
<summary>a loaded file shows no private path</summary>

**Expected:** a rule of finalUNC and not of a public standard: the chunk name of a loaded file, and its error text, do not contain a folder of the PC

**How to fix:** Give the path of the script, or only the file name, to luau\_load as the chunk name. Each error and each debug.info call in the file shows the chunk name

</details>
<details>
<summary>a syntax error shows no private path</summary>

**Expected:** a rule of finalUNC and not of a public standard: the message of loadfile for a file with a syntax error does not contain a folder of the PC

**How to fix:** Give the path of the script, or only the file name, to luau\_load as the chunk name. The compiler puts the chunk name in front of each message

</details>
<!-- checks:end -->

## See also

- [listfiles](../Filesystem/listfiles.md): lists a folder
- [loadfile](../Filesystem/loadfile.md): loads a file
- [Outside files stay unknown](Outside-files-stay-unknown.md): answers that show if a file exists
