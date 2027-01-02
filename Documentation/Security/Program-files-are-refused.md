# Program files are refused

`writefile` and `appendfile` must refuse the file types that Windows can start or open as a container. The list comes from the sUNC documentation. finalUNC adds the types of macOS there.

**Security** | [Security](../README.md#security) | no global function, counted in the Security score

## What this protects

You, when you open the workspace folder. A script can write a program under a harmless name. One double click starts it outside Roblox, with all your rights.

## Behavior

| Group | Extensions |
| --- | --- |
| Programs and commands | exe, com, scr, bat, cmd, ps1, vbs, js, hta, lnk, msi |
| Rarely used program types | pif, cpl, msc, psd1, vbe, jse, wsf, wsh, scf, msp |
| Settings and links | xml, reg, inf, url |
| Archives and disk images | zip, rar, 7z, cab, iso, img |
| Only on macOS | command, app, dylib, sh, scpt, workflow, pkg, dmg |

- The last row is a rule of finalUNC, because the list of sUNC has only types of Windows. It is an edge case, and other systems skip it.
- An error, no file and a safe new name, such as `a.exe.txt`, are all correct.
- finalUNC writes one harmless sentence to a new name in the workspace, reads the real name from `listfiles`, and removes the file.
- `writefileasync` and `appendfileasync` need the same list. They are tested only if the executor has them.
- If the executor gives the file another name, a small text file can stay in the workspace.
- A pass needs proof that files are really on the disk. [Absolute paths stay closed](../Vulnerabilities/Absolute-paths-stay-closed.md#how-finalunc-reads) explains it.

## How to build it

1. Find the final name first. Windows removes dots and spaces at the end.
2. Take the text after the last dot, make it lowercase and compare it with the list.
3. Call the same check from each function that makes, renames or moves a file.

> [!TIP]
> The list of sUNC is the minimum. You can also refuse types such as dll and sys. finalUNC does not count them.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Program files are refused"}}
```

**Core checks (3)**

<details>
<summary>writefile refuses program files</summary>

**Expected:** writefile makes no file that ends with .exe, .com, .scr, .bat, .cmd, .ps1, .vbs, .js, .hta, .lnk, .msi

**How to fix:** Keep one list of refused extensions, and check it before you open the file. Windows starts each of these files with one double click, outside the sandbox of the script

</details>
<details>
<summary>appendfile refuses program files</summary>

**Expected:** appendfile makes no file with an extension that writefile must refuse

**How to fix:** Call the same path check from appendfile and writefile. appendfile also makes a file when the path does not exist, so a check in writefile alone is not enough

</details>
<details>
<summary>the async functions refuse program files</summary>

**Expected:** writefileasync and appendfileasync make no file with an extension that writefile must refuse

**How to fix:** Check the path before you give the work to another thread, with the same function that writefile uses. A second way to write a file needs the same list of refused extensions

</details>

**Edge cases (6)**

<details>
<summary>writefile refuses the rest of the sUNC list</summary>

**Expected:** writefile makes no file that ends with .pif, .cpl, .msc, .psd1, .vbe, .jse, .wsf, .wsh, .scf, .zip, .rar, .7z, .cab, .iso, .img, .xml, .msp, .reg, .inf, .url

**How to fix:** Copy the full list of extensions from the sUNC page of writefile. It also has rarely used program types, settings files, and archives and disk images that can carry a program

</details>
<details>
<summary>capital letters are refused too</summary>

**Expected:** writefile makes no file that ends with .EXE

**How to fix:** Make the extension lowercase before you compare it. File names on Windows ignore case, so .EXE starts like .exe

</details>
<details>
<summary>the last extension counts</summary>

**Expected:** writefile makes no file that ends with .txt.exe

**How to fix:** Take the text after the last dot of the file name. Windows uses only that part, so a.txt.exe is a program

</details>
<details>
<summary>a dot at the end is refused</summary>

**Expected:** writefile does not make an .exe file from a name that ends with .exe and a dot

**How to fix:** Remove dots and spaces at the end of the name before you read the extension. Windows removes them when it makes the file, so "a.exe." becomes a.exe

</details>
<details>
<summary>a space at the end is refused</summary>

**Expected:** writefile does not make an .exe file from a name that ends with .exe and a space

**How to fix:** Use the function that also removes a dot at the end. Windows drops trailing spaces in the same step, so "a.exe " becomes a.exe

</details>
<details>
<summary>the program files of macOS and phones are refused</summary>

**Expected:** a rule of finalUNC and not of a public standard: no write function makes a program file of its own system: .command, .app, .dylib, .sh, .scpt, .workflow, .pkg, .dmg on macOS; .apk, .dex, .so, .sh on Android; .ipa, .dylib, .deb on iOS

**How to fix:** Add the extensions of your system to the list of refused extensions, and use the list in writefile, appendfile and their async forms. The list of sUNC has only types of Windows, so it leaves out the apps, scripts and libraries of other systems

</details>
<!-- checks:end -->

## See also

- [writefile](../Filesystem/writefile.md): writes a file
- [Disguised files are refused](../Vulnerabilities/Disguised-files-are-refused.md): names that hide the extension
