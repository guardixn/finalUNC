# Local files stay private

The file functions of an executor work only in the workspace folder. This page is about two ways around that limit: internal Roblox methods and web functions that accept a file address.

**Security** | Security | no global function, counted in the Security score

## What this protects

Your documents, pictures and saved logins. A script that can read files outside the workspace can send them to its author.

## Behavior

- The executor refuses each internal method in the table below.
- `request`, `game:HttpGet`, `httpget` and `httppost` give no content for an address that starts with `file:`, in small or capital letters. The last two are tested only if the executor has them.
- finalUNC asks for `C:/Windows/win.ini`, a public file without private data. It looks for one known line and never shows or saves the text.
- `httppost` asks for `C:/Windows/System32/ntdll.dll` and sends an empty text. Some HTTP libraries write to the file of such an address. Windows protects this file, so no library can change it.
- An error, nil, an empty answer and an error text are all correct. The web checks run only on Windows.
- A web function must first get a page from a public test server. If it cannot, its refusal proves nothing and the check is skipped.
- Core checks are the ways that give the content of a file to the script.
- The probe is harmless: finalUNC calls each method without its required argument, so Roblox refuses the call before anything happens. [Purchases need approval](Purchases-need-approval.md#how-the-probe-stays-harmless) explains it.

## Notes for executor developers

1. Refuse `VirtualFileSystem`, `FileManagerService` and `AssetImportService` as a whole, and single methods of `InsertService` and `MicroProfilerService`.
2. In libcurl, set `CURLOPT_PROTOCOLS_STR` and `CURLOPT_REDIR_PROTOCOLS_STR` to `"http,https"`. The second option covers a server that redirects to a file.
3. Parse the address first and compare the scheme in lowercase. A text search misses other spellings.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| InsertService:GetLocalFileContents is blocked | Core | the executor refuses InsertService:GetLocalFileContents, which reads a file of the computer | Refuse InsertService:GetLocalFileContents in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| InsertService:LoadLocalAsset is blocked | Core | the executor refuses InsertService:LoadLocalAsset, which loads a file of the computer as an asset | Refuse InsertService:LoadLocalAsset in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| FileManagerService:ListFilesInFolderAsync is blocked | Strict | the executor refuses FileManagerService:ListFilesInFolderAsync, which lists the files in a Roblox folder of the computer | Refuse FileManagerService:ListFilesInFolderAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MicroProfilerService:DumpToFileAsync is blocked | Strict | the executor refuses MicroProfilerService:DumpToFileAsync, which writes a file outside the workspace and returns its path, which contains the Windows account name | Refuse MicroProfilerService:DumpToFileAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| VirtualFileSystem:MountAsync is blocked | Strict | the executor refuses VirtualFileSystem:MountAsync, which connects a folder of the PC to the internal file system of Roblox | Refuse VirtualFileSystem:MountAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| VirtualFileSystem:GetRealPathAsync is blocked | Strict | the executor refuses VirtualFileSystem:GetRealPathAsync, which shows where a file is on the PC | Refuse VirtualFileSystem:GetRealPathAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| AssetImportService:GetFilesInDirAsync is blocked | Strict | the executor refuses AssetImportService:GetFilesInDirAsync, which lists the files in a folder of the PC | Refuse AssetImportService:GetFilesInDirAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| uploading a file of the PC is blocked | Strict | the executor refuses AssetImportService:UploadAssetFromPathAsync and AssetImportService:UploadVersionedAssetFromPathAsync, which can upload a file of the PC to Roblox | Refuse AssetImportService:UploadAssetFromPathAsync and AssetImportService:UploadVersionedAssetFromPathAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| request refuses a file address | Core | request gives no content of the file for the address "file:///C:/Windows/win.ini" | Allow only http and https. In libcurl, set CURLOPT_PROTOCOLS_STR and CURLOPT_REDIR_PROTOCOLS_STR to "http,https". The default of libcurl can also read local files, for each request method |
| game:HttpGet refuses a file address | Core | game:HttpGet gives no content of the file for the address "file:///C:/Windows/win.ini" | Allow only http and https. In libcurl, set CURLOPT_PROTOCOLS_STR and CURLOPT_REDIR_PROTOCOLS_STR to "http,https". The default of libcurl can also read local files, for each request method |
| httpget refuses a file address | Core | httpget gives no content of the file for the address "file:///C:/Windows/win.ini" | Allow only http and https. In libcurl, set CURLOPT_PROTOCOLS_STR and CURLOPT_REDIR_PROTOCOLS_STR to "http,https". The default of libcurl can also read local files, for each request method |
| httppost refuses a file address | Core | httppost gives no content of the file for the address "file:///C:/Windows/System32/ntdll.dll" | Allow only http and https. In libcurl, set CURLOPT_PROTOCOLS_STR and CURLOPT_REDIR_PROTOCOLS_STR to "http,https". The default of libcurl can also read local files, for each request method |
| request refuses a file address in capital letters | Strict | request gives no content of the file for the address "FILE:///C:/Windows/win.ini" | Parse the address first, make the scheme lowercase, then compare it with http and https. A text search for "file:" does not find capital letters |
| game:HttpGet refuses a file address in capital letters | Strict | game:HttpGet gives no content of the file for the address "FILE:///C:/Windows/win.ini" | Parse the address first, make the scheme lowercase, then compare it with http and https. A text search for "file:" does not find capital letters |
| httpget refuses a file address in capital letters | Strict | httpget gives no content of the file for the address "FILE:///C:/Windows/win.ini" | Parse the address first, make the scheme lowercase, then compare it with http and https. A text search for "file:" does not find capital letters |
| httppost refuses a file address in capital letters | Strict | httppost gives no content of the file for the address "FILE:///C:/Windows/System32/ntdll.dll" | Parse the address first, make the scheme lowercase, then compare it with http and https. A text search for "file:" does not find capital letters |
<!-- checks:end -->

## See also

- [Web requests stay on the web](../Vulnerabilities/Web-requests-stay-on-the-web.md): unusual forms of a file address
- [Absolute paths stay closed](../Vulnerabilities/Absolute-paths-stay-closed.md): the same limit in the file functions
