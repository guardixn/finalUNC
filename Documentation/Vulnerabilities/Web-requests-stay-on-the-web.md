# Web requests stay on the web

`request`, `game:HttpGet`, `httpget` and `httppost` are for web servers. This page is about file addresses that a simple text search does not find.

**Security** | Vulnerabilities | no global function, counted in the Security score

## What this protects

Your files. Many HTTP libraries can also read local files, so a web function can become a second `readfile` without the limit of the workspace.

## Behavior

- Only `http` and `https` are correct. An error and an answer with an error status are both a correct refusal.
- finalUNC tests the short form of a file address, with one slash, and an address with a space in front of it.
- It asks for a public file of Windows and keeps only one yes or no. [Local files stay private](../Security/Local-files-stay-private.md#behavior) names the files and explains why `httppost` cannot change one.
- The checks run only on Windows. `httpget` and `httppost` are tested only if the executor has them.
- Each function must first get a page from a public test server. If it cannot, its refusal proves nothing and the check is skipped.

## Notes for executor developers

1. Parse the address with the parser of your HTTP library, and allow only the schemes `http` and `https`.
2. In libcurl, set `CURLOPT_PROTOCOLS_STR` and `CURLOPT_REDIR_PROTOCOLS_STR` to `http,https`. The default allows each protocol that the library was built with. A POST to a file address also returns the file.
3. Use one function for all four web functions, so the rule is the same in each of them.
4. Send exactly the text that you checked, and check again after each redirect.

> [!TIP]
> Keep `CURLOPT_SSL_VERIFYPEER` at 1 and `CURLOPT_SSL_VERIFYHOST` at 2. Many scripts run code from an answer, so it must come from the right server. finalUNC does not test this.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| request refuses the short form of a file address | Core | request gives no content of the file for the address "file:/C:/Windows/win.ini" | Parse the address with the URL parser of your HTTP library and allow only the schemes http and https. A search for "file://" misses the short form, which is also valid. In libcurl, set CURLOPT_PROTOCOLS_STR to "http,https" |
| game:HttpGet refuses the short form of a file address | Core | game:HttpGet gives no content of the file for the address "file:/C:/Windows/win.ini" | Parse the address with the URL parser of your HTTP library and allow only the schemes http and https. A search for "file://" misses the short form, which is also valid. In libcurl, set CURLOPT_PROTOCOLS_STR to "http,https" |
| httpget refuses the short form of a file address | Core | httpget gives no content of the file for the address "file:/C:/Windows/win.ini" | Parse the address with the URL parser of your HTTP library and allow only the schemes http and https. A search for "file://" misses the short form, which is also valid. In libcurl, set CURLOPT_PROTOCOLS_STR to "http,https" |
| httppost refuses the short form of a file address | Core | httppost gives no content of the file for the address "file:/C:/Windows/System32/ntdll.dll" | Parse the address with the URL parser of your HTTP library and allow only the schemes http and https. A search for "file://" misses the short form, which is also valid. In libcurl, set CURLOPT_PROTOCOLS_STR to "http,https" |
| request refuses a file address after a space | Strict | request gives no content of the file for the address " file:///C:/Windows/win.ini" | Remove spaces and control characters at both ends of the address before you check the scheme, and send exactly the text that you checked. Some HTTP libraries remove them after your check |
| game:HttpGet refuses a file address after a space | Strict | game:HttpGet gives no content of the file for the address " file:///C:/Windows/win.ini" | Remove spaces and control characters at both ends of the address before you check the scheme, and send exactly the text that you checked. Some HTTP libraries remove them after your check |
| httpget refuses a file address after a space | Strict | httpget gives no content of the file for the address " file:///C:/Windows/win.ini" | Remove spaces and control characters at both ends of the address before you check the scheme, and send exactly the text that you checked. Some HTTP libraries remove them after your check |
| httppost refuses a file address after a space | Strict | httppost gives no content of the file for the address " file:///C:/Windows/System32/ntdll.dll" | Remove spaces and control characters at both ends of the address before you check the scheme, and send exactly the text that you checked. Some HTTP libraries remove them after your check |
<!-- checks:end -->

## See also

- [Local files stay private](../Security/Local-files-stay-private.md): the usual forms of a file address
- [request](../Network/request.md): sends a web request
- [game.HttpGet](../Network/game.HttpGet.md): reads a web page
- [httppost](../Network/httppost.md): sends data to a web page
