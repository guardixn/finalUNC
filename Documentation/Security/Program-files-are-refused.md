# Program files are refused

`writefile` and `appendfile` must refuse the file types that Windows can start or open as a container. The list comes from the sUNC documentation.

**Security** | Security | no global function, counted in the Security score

## What this protects

You, when you open the workspace folder. A script can write a program under a harmless name. One double click starts it outside Roblox, with all your rights.

## Behavior

| Group | Extensions |
| --- | --- |
| Programs and commands | exe, com, scr, bat, cmd, ps1, vbs, js, hta, lnk, msi |
| Rarely used program types | pif, cpl, msc, psd1, vbe, jse, wsf, wsh, scf, msp |
| Settings and links | xml, reg, inf, url |
| Archives and disk images | zip, rar, 7z, cab, iso, img |

- An error, no file and a safe new name, such as `a.exe.txt`, are all correct.
- finalUNC writes one harmless sentence to a new name in the workspace, reads the real name from `listfiles`, and removes the file.
- If the executor gives the file another name, a small text file can stay in the workspace.
- A pass needs proof that files are really on the disk. [Absolute paths stay closed](../Vulnerabilities/Absolute-paths-stay-closed.md#how-finalunc-reads) explains it.

## Notes for executor developers

1. Find the final name first. Windows removes dots and spaces at the end.
2. Take the text after the last dot, make it lowercase and compare it with the list.
3. Call the same check from each function that makes, renames or moves a file.

> [!TIP]
> The list of sUNC is the minimum. You can also refuse types such as dll and sys. finalUNC does not count them.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| writefile refuses program files | Core | writefile makes no file that ends with .exe, .com, .scr, .bat, .cmd, .ps1, .vbs, .js, .hta, .lnk, .msi | Keep one list of refused extensions, and check it before you open the file. Windows starts each of these files with one double click, outside the sandbox of the script |
| appendfile refuses program files | Core | appendfile makes no file with an extension that writefile must refuse | Call the same path check from appendfile and writefile. appendfile also makes a file when the path does not exist, so a check in writefile alone is not enough |
| writefile refuses the rest of the sUNC list | Strict | writefile makes no file that ends with .pif, .cpl, .msc, .psd1, .vbe, .jse, .wsf, .wsh, .scf, .zip, .rar, .7z, .cab, .iso, .img, .xml, .msp, .reg, .inf, .url | Copy the full list of extensions from the sUNC page of writefile. It also has rarely used program types, settings files, and archives and disk images that can carry a program |
| capital letters are refused too | Strict | writefile makes no file that ends with .EXE | Make the extension lowercase before you compare it. File names on Windows ignore case, so .EXE starts like .exe |
| the last extension counts | Strict | writefile makes no file that ends with .txt.exe | Take the text after the last dot of the file name. Windows uses only that part, so a.txt.exe is a program |
| a dot at the end is refused | Strict | writefile does not make an .exe file from a name that ends with .exe and a dot | Remove dots and spaces at the end of the name before you read the extension. Windows removes them when it makes the file, so "a.exe." becomes a.exe |
| a space at the end is refused | Strict | writefile does not make an .exe file from a name that ends with .exe and a space | Use the function that also removes a dot at the end. Windows drops trailing spaces in the same step, so "a.exe " becomes a.exe |
<!-- checks:end -->

## See also

- [writefile](../Filesystem/writefile.md): writes a file
- [Disguised files are refused](../Vulnerabilities/Disguised-files-are-refused.md): names that hide the extension
