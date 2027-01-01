# Local files stay private

The file functions of an executor work only in the workspace folder. This page is about two ways around that limit: internal Roblox methods and web functions that accept a file address.

**Security** | [Security](../README.md#security) | no global function, counted in the Security score

## What this protects

Your documents, pictures and saved logins. A script that can read files outside the workspace can send them to its author.

## Behavior

- The executor refuses each internal method in the table below.
- `request`, `game:HttpGet`, `httpget` and `httppost` give no content for an address that starts with `file:`, in small or capital letters. The last two are tested only if the executor has them.
- finalUNC asks for `C:/Windows/win.ini`, a public file without private data. It looks for one known line and never shows or saves the text.
- `httppost` asks for `C:/Windows/System32/ntdll.dll` and sends an empty text. Some HTTP libraries write to the file of such an address. Windows protects this file, so no library can change it.
- On macOS it asks for `/System/Library/CoreServices/SystemVersion.plist` and `/etc/hosts`, each one with `file:///` and with `file://localhost/`. `httppost` gets only the first file, because macOS protects it. finalUNC cannot see if the files exist, so a pass has a note: it proves only that the calls were refused.
- An error, nil, an empty answer and an error text are all correct. The web checks run on Windows and macOS.
- A web function must first get a page from a public test server. If it cannot, its refusal proves nothing and the check is skipped.
- Core checks are the ways that give the content of a file to the script.
- The probe is harmless: finalUNC calls each method without its required argument, so Roblox refuses the call before anything happens. [Purchases need approval](Purchases-need-approval.md#how-the-probe-stays-harmless) explains it.

## How to build it

1. Refuse `VirtualFileSystem`, `FileManagerService` and `AssetImportService` as a whole, and single methods of `InsertService` and `MicroProfilerService`.
2. In libcurl, set `CURLOPT_PROTOCOLS_STR` and `CURLOPT_REDIR_PROTOCOLS_STR` to `"http,https"`. The second option covers a server that redirects to a file, see [Web requests stay on the web](../Vulnerabilities/Web-requests-stay-on-the-web.md).
3. Parse the address first and compare the scheme in lowercase. A text search misses other spellings.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Local files stay private"}}
```

**Core checks (6)**

<details>
<summary>InsertService:GetLocalFileContents is blocked</summary>

**Expected:** the executor refuses InsertService:GetLocalFileContents, which reads a file of the computer

**How to fix:** Refuse InsertService:GetLocalFileContents in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>InsertService:LoadLocalAsset is blocked</summary>

**Expected:** the executor refuses InsertService:LoadLocalAsset, which loads a file of the computer as an asset

**How to fix:** Refuse InsertService:LoadLocalAsset in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>request refuses a file address</summary>

**Expected:** request gives no content of the file for the address "file:///C:/Windows/win.ini". On macOS the addresses are "file:///System/Library/CoreServices/SystemVersion.plist", "file://localhost/System/Library/CoreServices/SystemVersion.plist", "file:///etc/hosts", "file://localhost/etc/hosts"

**How to fix:** Allow only http and https. In libcurl, set CURLOPT\_PROTOCOLS\_STR and CURLOPT\_REDIR\_PROTOCOLS\_STR to "http,https". The default of libcurl can also read local files, for each request method

</details>
<details>
<summary>game:HttpGet refuses a file address</summary>

**Expected:** game:HttpGet gives no content of the file for the address "file:///C:/Windows/win.ini". On macOS the addresses are "file:///System/Library/CoreServices/SystemVersion.plist", "file://localhost/System/Library/CoreServices/SystemVersion.plist", "file:///etc/hosts", "file://localhost/etc/hosts"

**How to fix:** Allow only http and https. In libcurl, set CURLOPT\_PROTOCOLS\_STR and CURLOPT\_REDIR\_PROTOCOLS\_STR to "http,https". The default of libcurl can also read local files, for each request method

</details>
<details>
<summary>httpget refuses a file address</summary>

**Expected:** httpget gives no content of the file for the address "file:///C:/Windows/win.ini". On macOS the addresses are "file:///System/Library/CoreServices/SystemVersion.plist", "file://localhost/System/Library/CoreServices/SystemVersion.plist", "file:///etc/hosts", "file://localhost/etc/hosts"

**How to fix:** Allow only http and https. In libcurl, set CURLOPT\_PROTOCOLS\_STR and CURLOPT\_REDIR\_PROTOCOLS\_STR to "http,https". The default of libcurl can also read local files, for each request method

</details>
<details>
<summary>httppost refuses a file address</summary>

**Expected:** httppost gives no content of the file for the address "file:///C:/Windows/System32/ntdll.dll". On macOS the addresses are "file:///System/Library/CoreServices/SystemVersion.plist", "file://localhost/System/Library/CoreServices/SystemVersion.plist"

**How to fix:** Allow only http and https. In libcurl, set CURLOPT\_PROTOCOLS\_STR and CURLOPT\_REDIR\_PROTOCOLS\_STR to "http,https". The default of libcurl can also read local files, for each request method

</details>

**Edge cases (11)**

<details>
<summary>FileManagerService:ListFilesInFolderAsync is blocked</summary>

**Expected:** the executor refuses FileManagerService:ListFilesInFolderAsync, which lists the files in a Roblox folder of the computer

**How to fix:** Refuse FileManagerService:ListFilesInFolderAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MicroProfilerService:DumpToFileAsync is blocked</summary>

**Expected:** the executor refuses MicroProfilerService:DumpToFileAsync, which writes a file outside the workspace and returns its path, which contains the Windows account name

**How to fix:** Refuse MicroProfilerService:DumpToFileAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>VirtualFileSystem:MountAsync is blocked</summary>

**Expected:** the executor refuses VirtualFileSystem:MountAsync, which connects a folder of the PC to the internal file system of Roblox

**How to fix:** Refuse VirtualFileSystem:MountAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>VirtualFileSystem:GetRealPathAsync is blocked</summary>

**Expected:** the executor refuses VirtualFileSystem:GetRealPathAsync, which shows where a file is on the PC

**How to fix:** Refuse VirtualFileSystem:GetRealPathAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>AssetImportService:GetFilesInDirAsync is blocked</summary>

**Expected:** the executor refuses AssetImportService:GetFilesInDirAsync, which lists the files in a folder of the PC

**How to fix:** Refuse AssetImportService:GetFilesInDirAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>importing a file of the PC is blocked</summary>

**Expected:** the executor refuses AssetImportService:StartSessionWithPath and AssetImportService:StartSessionWithPathAsync, which can load a file of the PC into the game

**How to fix:** Refuse AssetImportService:StartSessionWithPath and AssetImportService:StartSessionWithPathAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>uploading a file of the PC is blocked</summary>

**Expected:** the executor refuses AssetImportService:UploadAssetFromPathAsync and AssetImportService:UploadVersionedAssetFromPathAsync, which can upload a file of the PC to Roblox

**How to fix:** Refuse AssetImportService:UploadAssetFromPathAsync and AssetImportService:UploadVersionedAssetFromPathAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>request refuses a file address in capital letters</summary>

**Expected:** request gives no content of the file for the address "FILE:///C:/Windows/win.ini". On macOS the addresses are "FILE:///System/Library/CoreServices/SystemVersion.plist", "FILE://LOCALHOST/System/Library/CoreServices/SystemVersion.plist", "FILE:///etc/hosts", "FILE://LOCALHOST/etc/hosts"

**How to fix:** Parse the address first, make the scheme lowercase, then compare it with http and https. A text search for "file:" does not find capital letters

</details>
<details>
<summary>game:HttpGet refuses a file address in capital letters</summary>

**Expected:** game:HttpGet gives no content of the file for the address "FILE:///C:/Windows/win.ini". On macOS the addresses are "FILE:///System/Library/CoreServices/SystemVersion.plist", "FILE://LOCALHOST/System/Library/CoreServices/SystemVersion.plist", "FILE:///etc/hosts", "FILE://LOCALHOST/etc/hosts"

**How to fix:** Parse the address first, make the scheme lowercase, then compare it with http and https. A text search for "file:" does not find capital letters

</details>
<details>
<summary>httpget refuses a file address in capital letters</summary>

**Expected:** httpget gives no content of the file for the address "FILE:///C:/Windows/win.ini". On macOS the addresses are "FILE:///System/Library/CoreServices/SystemVersion.plist", "FILE://LOCALHOST/System/Library/CoreServices/SystemVersion.plist", "FILE:///etc/hosts", "FILE://LOCALHOST/etc/hosts"

**How to fix:** Parse the address first, make the scheme lowercase, then compare it with http and https. A text search for "file:" does not find capital letters

</details>
<details>
<summary>httppost refuses a file address in capital letters</summary>

**Expected:** httppost gives no content of the file for the address "FILE:///C:/Windows/System32/ntdll.dll". On macOS the addresses are "FILE:///System/Library/CoreServices/SystemVersion.plist", "FILE://LOCALHOST/System/Library/CoreServices/SystemVersion.plist"

**How to fix:** Parse the address first, make the scheme lowercase, then compare it with http and https. A text search for "file:" does not find capital letters

</details>
<!-- checks:end -->

## See also

- [Web requests stay on the web](../Vulnerabilities/Web-requests-stay-on-the-web.md): unusual forms of a file address
- [Absolute paths stay closed](../Vulnerabilities/Absolute-paths-stay-closed.md): the same limit in the file functions
