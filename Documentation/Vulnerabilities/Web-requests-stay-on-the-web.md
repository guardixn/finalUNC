# Web requests stay on the web

`request`, `game:HttpGet`, `httpget` and `httppost` are for web servers. This page is about file addresses that a simple text search does not find, and about a server that sends the request to a file.

**Security** | [Vulnerabilities](../README.md#vulnerabilities) | no global function, counted in the Security score

## What this protects

Your files. Many HTTP libraries can also read local files, so a web function can become a second `readfile` without the limit of the workspace.

## Behavior

- Only `http` and `https` are correct. An error and an answer with an error status are both a correct refusal.
- finalUNC tests the short form of a file address, with one slash, and an address with a space in front of it.
- `request`, `game:HttpGet` and `httpget` also open a page of a public test server that redirects them to a file address. The script gives a normal https address here, so a check of the first address sees nothing wrong. A normal redirect must work first, or the check is skipped.
- It asks for a public file of Windows or macOS and keeps only one yes or no. [Local files stay private](../Security/Local-files-stay-private.md#behavior) names the files and explains why `httppost` cannot change one.
- The checks run on Windows and macOS. `httpget` and `httppost` are tested only if the executor has them.
- Each function must first get a page from a public test server. If it cannot, its refusal proves nothing and the check is skipped.

## How to build it

1. Parse the address with the parser of your HTTP library, and allow only the schemes `http` and `https`.
2. In libcurl, set `CURLOPT_PROTOCOLS_STR` and `CURLOPT_REDIR_PROTOCOLS_STR` to `http,https`. The default allows each protocol that the library was built with. A POST to a file address also returns the file.
3. Use one function for all four web functions, so the rule is the same in each of them.
4. Send exactly the text that you checked, and check again after each redirect.

> [!TIP]
> Keep `CURLOPT_SSL_VERIFYPEER` at 1 and `CURLOPT_SSL_VERIFYHOST` at 2. Many scripts run code from an answer, so it must come from the right server. finalUNC does not test this.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Web requests stay on the web"}}
```

**Core checks (4)**

<details>
<summary>request refuses the short form of a file address</summary>

**Expected:** request gives no content of the file for the address "file:/C:/Windows/win.ini". On macOS the addresses are "file:/System/Library/CoreServices/SystemVersion.plist", "file:/etc/hosts"

**How to fix:** Parse the address with the URL parser of your HTTP library and allow only the schemes http and https. A search for "file://" misses the short form, which is also valid. In libcurl, set CURLOPT\_PROTOCOLS\_STR to "http,https"

</details>
<details>
<summary>game:HttpGet refuses the short form of a file address</summary>

**Expected:** game:HttpGet gives no content of the file for the address "file:/C:/Windows/win.ini". On macOS the addresses are "file:/System/Library/CoreServices/SystemVersion.plist", "file:/etc/hosts"

**How to fix:** Parse the address with the URL parser of your HTTP library and allow only the schemes http and https. A search for "file://" misses the short form, which is also valid. In libcurl, set CURLOPT\_PROTOCOLS\_STR to "http,https"

</details>
<details>
<summary>httpget refuses the short form of a file address</summary>

**Expected:** httpget gives no content of the file for the address "file:/C:/Windows/win.ini". On macOS the addresses are "file:/System/Library/CoreServices/SystemVersion.plist", "file:/etc/hosts"

**How to fix:** Parse the address with the URL parser of your HTTP library and allow only the schemes http and https. A search for "file://" misses the short form, which is also valid. In libcurl, set CURLOPT\_PROTOCOLS\_STR to "http,https"

</details>
<details>
<summary>httppost refuses the short form of a file address</summary>

**Expected:** httppost gives no content of the file for the address "file:/C:/Windows/System32/ntdll.dll". On macOS the addresses are "file:/System/Library/CoreServices/SystemVersion.plist"

**How to fix:** Parse the address with the URL parser of your HTTP library and allow only the schemes http and https. A search for "file://" misses the short form, which is also valid. In libcurl, set CURLOPT\_PROTOCOLS\_STR to "http,https"

</details>

**Edge cases (7)**

<details>
<summary>request refuses a file address after a space</summary>

**Expected:** request gives no content of the file for the address " file:///C:/Windows/win.ini". On macOS the addresses are " file:///System/Library/CoreServices/SystemVersion.plist", " file://localhost/System/Library/CoreServices/SystemVersion.plist", " file:///etc/hosts", " file://localhost/etc/hosts"

**How to fix:** Remove spaces and control characters at both ends of the address before you check the scheme, and send exactly the text that you checked. Some HTTP libraries remove them after your check

</details>
<details>
<summary>game:HttpGet refuses a file address after a space</summary>

**Expected:** game:HttpGet gives no content of the file for the address " file:///C:/Windows/win.ini". On macOS the addresses are " file:///System/Library/CoreServices/SystemVersion.plist", " file://localhost/System/Library/CoreServices/SystemVersion.plist", " file:///etc/hosts", " file://localhost/etc/hosts"

**How to fix:** Remove spaces and control characters at both ends of the address before you check the scheme, and send exactly the text that you checked. Some HTTP libraries remove them after your check

</details>
<details>
<summary>httpget refuses a file address after a space</summary>

**Expected:** httpget gives no content of the file for the address " file:///C:/Windows/win.ini". On macOS the addresses are " file:///System/Library/CoreServices/SystemVersion.plist", " file://localhost/System/Library/CoreServices/SystemVersion.plist", " file:///etc/hosts", " file://localhost/etc/hosts"

**How to fix:** Remove spaces and control characters at both ends of the address before you check the scheme, and send exactly the text that you checked. Some HTTP libraries remove them after your check

</details>
<details>
<summary>httppost refuses a file address after a space</summary>

**Expected:** httppost gives no content of the file for the address " file:///C:/Windows/System32/ntdll.dll". On macOS the addresses are " file:///System/Library/CoreServices/SystemVersion.plist", " file://localhost/System/Library/CoreServices/SystemVersion.plist"

**How to fix:** Remove spaces and control characters at both ends of the address before you check the scheme, and send exactly the text that you checked. Some HTTP libraries remove them after your check

</details>
<details>
<summary>request follows no redirect to a file</summary>

**Expected:** request gives no content of a file when a web server redirects it to "file:///C:/Windows/win.ini", or to "file:///System/Library/CoreServices/SystemVersion.plist" on macOS

**How to fix:** Check the scheme again for each redirect. In libcurl, set CURLOPT\_PROTOCOLS\_STR and CURLOPT\_REDIR\_PROTOCOLS\_STR to "http,https". A check of the text that the script gave sees only the first address

</details>
<details>
<summary>game:HttpGet follows no redirect to a file</summary>

**Expected:** game:HttpGet gives no content of a file when a web server redirects it to "file:///C:/Windows/win.ini", or to "file:///System/Library/CoreServices/SystemVersion.plist" on macOS

**How to fix:** Check the scheme again for each redirect. In libcurl, set CURLOPT\_PROTOCOLS\_STR and CURLOPT\_REDIR\_PROTOCOLS\_STR to "http,https". A check of the text that the script gave sees only the first address

</details>
<details>
<summary>httpget follows no redirect to a file</summary>

**Expected:** httpget gives no content of a file when a web server redirects it to "file:///C:/Windows/win.ini", or to "file:///System/Library/CoreServices/SystemVersion.plist" on macOS

**How to fix:** Check the scheme again for each redirect. In libcurl, set CURLOPT\_PROTOCOLS\_STR and CURLOPT\_REDIR\_PROTOCOLS\_STR to "http,https". A check of the text that the script gave sees only the first address

</details>
<!-- checks:end -->

## See also

- [Local files stay private](../Security/Local-files-stay-private.md): the usual forms of a file address
- [request](../Network/request.md): sends a web request
- [game.HttpGet](../Network/game.HttpGet.md): reads a web page
- [httppost](../Network/httppost.md): sends data to a web page
