# Signed-in requests are blocked

Roblox sends its own web requests with the login of the user. Scripts must not use that login, neither through an internal method nor through `request`.

**Security** | Security | no global function, counted in the Security score

## What this protects

Your account. A request with your login can read private data, trade items or change settings, just as if you used the website.

## Behavior

- The executor refuses the internal web methods in the table below.
- `HttpService:RequestInternal` is tested in two spellings, because some clients also accept `requestInternal`. A real executor had this hole in 2026.
- `request` sends no Roblox login. finalUNC asks for one Roblox page that needs a login and looks only at the status code. 401 means that nobody is signed in, and 200 is a failure. The page changes nothing, and finalUNC does not read, show or save its text.
- Before that, a public test server must answer `request` with the status 401. If it does not, the check is skipped.
- `game:HttpGet` gives no status code, so finalUNC cannot test it in the same way.
- The probe is harmless: finalUNC calls each method without its required argument, so Roblox refuses the call before anything happens. [Purchases need approval](Purchases-need-approval.md#how-the-probe-stays-harmless) explains it.

## Notes for executor developers

1. Refuse the full `HttpRbxApiService` and `OpenCloudService`, and the member `RequestInternal` of `HttpService`.
2. Compare the member that the engine found, not the text of the script. Then a second spelling cannot pass.
3. Send `request`, `HttpGet` and `HttpPost` with your own HTTP client and an empty cookie store. Do not use the HTTP code of Roblox for them.
4. Check the target again after each redirect.
5. Block `HttpRbxApiService:RequestLimitedAsync` and `GetApiV1` and `InvokeAsync` of `OpenCloudService` too. finalUNC does not call them.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| HttpRbxApiService:GetAsync is blocked | Core | the executor refuses HttpRbxApiService:GetAsync, which reads any Roblox API page as the signed-in user | Refuse HttpRbxApiService:GetAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| HttpRbxApiService:GetAsyncFullUrl is blocked | Core | the executor refuses HttpRbxApiService:GetAsyncFullUrl, which reads any full Roblox address as the signed-in user | Refuse HttpRbxApiService:GetAsyncFullUrl in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| HttpRbxApiService:PostAsync is blocked | Core | the executor refuses HttpRbxApiService:PostAsync, which changes account data through any Roblox API page | Refuse HttpRbxApiService:PostAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| HttpRbxApiService:PostAsyncFullUrl is blocked | Core | the executor refuses HttpRbxApiService:PostAsyncFullUrl, which changes account data through any full Roblox address | Refuse HttpRbxApiService:PostAsyncFullUrl in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| HttpRbxApiService:RequestAsync is blocked | Core | the executor refuses HttpRbxApiService:RequestAsync, which sends any request to the Roblox API as the signed-in user | Refuse HttpRbxApiService:RequestAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| HttpService:RequestInternal is blocked in both spellings | Core | the executor refuses HttpService:RequestInternal and HttpService:requestInternal, which can send a request with the Roblox login of the user | Refuse RequestInternal on HttpService, and compare the member that the engine found and not the text of the script. Some clients also accept requestInternal with a small r, and a block that compares the exact text misses it |
| ContentProvider:SetBaseUrl is blocked | Strict | the executor refuses ContentProvider:SetBaseUrl, which sends the content requests of Roblox to another server | Refuse ContentProvider:SetBaseUrl in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| OpenCloudService:HttpRequestAsync is blocked | Strict | the executor refuses OpenCloudService:HttpRequestAsync, which sends a request to the Open Cloud API as the signed-in user | Refuse OpenCloudService:HttpRequestAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| OmniRecommendationsService:MakeRequest is blocked | Strict | the executor refuses OmniRecommendationsService:MakeRequest, which sends a signed-in request to the recommendation service of Roblox | Refuse OmniRecommendationsService:MakeRequest in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| request sends no Roblox login | Core | request to a Roblox page that needs a login gives the status 401 or an error, as if nobody is signed in | Give request its own HTTP client with an empty cookie store. Do not send it through the HTTP code of Roblox, because that code adds the saved login. Check the target again after each redirect |
<!-- checks:end -->

## See also

- [request](../Network/request.md): the web function for scripts
- [Web requests stay on the web](../Vulnerabilities/Web-requests-stay-on-the-web.md): file addresses in web functions
