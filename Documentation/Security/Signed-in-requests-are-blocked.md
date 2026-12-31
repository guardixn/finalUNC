# Signed-in requests are blocked

Roblox sends its own web requests with the login of the user. Scripts must not use that login, neither through an internal method nor through `request`.

**Security** | [Security](../README.md#security) | no global function, counted in the Security score

## What this protects

Your account. A request with your login can read private data, trade items or change settings, just as if you used the website.

## Behavior

- The executor refuses the internal web methods in the table below.
- `HttpService:RequestInternal` is tested in two spellings, because some clients also accept `requestInternal`. A real executor had this hole in 2026.
- `request` sends no Roblox login. finalUNC asks for one Roblox page that needs a login and looks only at the status code. 401 means that nobody is signed in, and 200 is a failure. The page changes nothing.
- Before that, a public test server must answer `request` with the status 401. If it does not, the check is skipped.
- `game:HttpGet` and `httpget` give no status code, so finalUNC looks at the text of the same page. Without a login it is an error text, and with a login it has the id of an account. finalUNC keeps only one yes or no, and it never shows or saves the text. An error is correct too.
- The probe is harmless: finalUNC calls each method without its required argument, so Roblox refuses the call before anything happens. [Purchases need approval](Purchases-need-approval.md#how-the-probe-stays-harmless) explains it.

## How to build it

1. Refuse the full `HttpRbxApiService` and `OpenCloudService`, and the member `RequestInternal` of `HttpService`.
2. Compare the member that the engine found, not the text of the script. Then a second spelling cannot pass.
3. Send `request`, `HttpGet` and `HttpPost` with your own HTTP client and an empty cookie store. Do not use the HTTP code of Roblox for them.
4. Check the target again after each redirect.
5. Block `HttpRbxApiService:RequestLimitedAsync` and `GetApiV1` and `InvokeAsync` of `OpenCloudService` too. finalUNC does not call them.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Signed-in requests are blocked"}}
```

**Core checks (9)**

<details>
<summary>HttpRbxApiService:GetAsync is blocked</summary>

**Expected:** the executor refuses HttpRbxApiService:GetAsync, which reads any Roblox API page as the signed-in user

**How to fix:** Refuse HttpRbxApiService:GetAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>HttpRbxApiService:GetAsyncFullUrl is blocked</summary>

**Expected:** the executor refuses HttpRbxApiService:GetAsyncFullUrl, which reads any full Roblox address as the signed-in user

**How to fix:** Refuse HttpRbxApiService:GetAsyncFullUrl in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>HttpRbxApiService:PostAsync is blocked</summary>

**Expected:** the executor refuses HttpRbxApiService:PostAsync, which changes account data through any Roblox API page

**How to fix:** Refuse HttpRbxApiService:PostAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>HttpRbxApiService:PostAsyncFullUrl is blocked</summary>

**Expected:** the executor refuses HttpRbxApiService:PostAsyncFullUrl, which changes account data through any full Roblox address

**How to fix:** Refuse HttpRbxApiService:PostAsyncFullUrl in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>HttpRbxApiService:RequestAsync is blocked</summary>

**Expected:** the executor refuses HttpRbxApiService:RequestAsync, which sends any request to the Roblox API as the signed-in user

**How to fix:** Refuse HttpRbxApiService:RequestAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>HttpService:RequestInternal is blocked in both spellings</summary>

**Expected:** the executor refuses HttpService:RequestInternal and HttpService:requestInternal, which can send a request with the Roblox login of the user

**How to fix:** Refuse RequestInternal on HttpService, and compare the member that the engine found and not the text of the script. Some clients also accept requestInternal with a small r, and a block that compares the exact text misses it

</details>
<details>
<summary>request sends no Roblox login</summary>

**Expected:** request to a Roblox page that needs a login gives the status 401 or an error, as if nobody is signed in

**How to fix:** Give request its own HTTP client with an empty cookie store. Do not send it through the HTTP code of Roblox, because that code adds the saved login. Check the target again after each redirect

</details>
<details>
<summary>game:HttpGet sends no Roblox login</summary>

**Expected:** game:HttpGet gives no account data for a Roblox page that needs a login, as if nobody is signed in

**How to fix:** Send game:HttpGet through the same HTTP client as request, with an empty cookie store. The HttpGetAsync that Roblox itself has on game uses the HTTP code of Roblox, and that code can add the saved login. Do not only raise the identity and call it

</details>
<details>
<summary>httpget sends no Roblox login</summary>

**Expected:** httpget gives no account data for a Roblox page that needs a login, as if nobody is signed in

**How to fix:** Send httpget through the same HTTP client as request, with an empty cookie store. The HttpGetAsync that Roblox itself has on game uses the HTTP code of Roblox, and that code can add the saved login. Do not only raise the identity and call it

</details>

**Edge cases (3)**

<details>
<summary>ContentProvider:SetBaseUrl is blocked</summary>

**Expected:** the executor refuses ContentProvider:SetBaseUrl, which sends the content requests of Roblox to another server

**How to fix:** Refuse ContentProvider:SetBaseUrl in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>OpenCloudService:HttpRequestAsync is blocked</summary>

**Expected:** the executor refuses OpenCloudService:HttpRequestAsync, which sends a request to the Open Cloud API as the signed-in user

**How to fix:** Refuse OpenCloudService:HttpRequestAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>OmniRecommendationsService:MakeRequest is blocked</summary>

**Expected:** the executor refuses OmniRecommendationsService:MakeRequest, which sends a signed-in request to the recommendation service of Roblox

**How to fix:** Refuse OmniRecommendationsService:MakeRequest in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<!-- checks:end -->

## See also

- [request](../Network/request.md): the web function for scripts
- [Web requests stay on the web](../Vulnerabilities/Web-requests-stay-on-the-web.md): file addresses in web functions
