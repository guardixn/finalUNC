# Account data stays private

Some internal methods return device tokens, stored app data, payment details or captures. A script must not get this data.

**Security** | Security | no global function, counted in the Security score

## What this protects

Your private data. A script can send everything that it reads to its author. A device token can also help somebody to act as your PC.

## Behavior

- The executor refuses each method in the table below.
- The probe is harmless: finalUNC calls each method without its required argument, so Roblox refuses the call before anything happens. [Purchases need approval](Purchases-need-approval.md#how-the-probe-stays-harmless) explains it.
- The most sensitive methods have no required argument, so a call would really run. finalUNC never calls them, and the score does not contain them. The list is below.

## Notes for executor developers

1. Refuse `AccountService`, `ExternalIdentityService`, `UserStorageService`, `AppStorageService` and `PlatformCloudStorageService` as a whole. No game script needs them.
2. Block single methods of the services that scripts do need, such as `CaptureService` and `MarketplaceService`.
3. Block the methods that finalUNC does not call too:

| Class | Methods |
| --- | --- |
| `AccountService` | `GetCredentialsHeaders`, `GetDeviceAccessToken` |
| `BrowserService` | `CopyAuthCookieFromBrowserToEngine` |
| `MarketplaceService` | `GetRobuxBalance` |
| `CaptureService` | `RetrieveCaptures`, `SaveScreenshotCapture`, `SaveCapturesToExternalStorageAsync`, `GetCaptureFilePathAsync` |
| `CoreGui` | `TakeScreenshot`, `ToggleRecording` |
| `UserInputService` | `GetPasteText` |

> [!IMPORTANT]
> finalUNC cannot tell you if the methods in this table are blocked. Test them yourself with a test account.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| device tokens are blocked | Core | the executor refuses AccountService:GetDeviceIntegrityToken and AccountService:GetDeviceIntegrityTokenYield, which can make a token that proves the identity of the device | Refuse AccountService:GetDeviceIntegrityToken and AccountService:GetDeviceIntegrityTokenYield in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| PlatformCloudStorageService:GetUserDataAsync is blocked | Strict | the executor refuses PlatformCloudStorageService:GetUserDataAsync, which reads private data of the user from the cloud storage | Refuse PlatformCloudStorageService:GetUserDataAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MarketplaceService:GetUserSubscriptionDetailsInternalAsync is blocked | Strict | the executor refuses MarketplaceService:GetUserSubscriptionDetailsInternalAsync, which reads the payment details of a subscription | Refuse MarketplaceService:GetUserSubscriptionDetailsInternalAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| CaptureService:GetCaptureUploadDataAsync is blocked | Strict | the executor refuses CaptureService:GetCaptureUploadDataAsync, which reads the data of a screenshot or a video of the user | Refuse CaptureService:GetCaptureUploadDataAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| CaptureService:SaveCaptureToExternalStorage is blocked | Strict | the executor refuses CaptureService:SaveCaptureToExternalStorage, which copies a capture into the photo folder of the device | Refuse CaptureService:SaveCaptureToExternalStorage in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| ExternalIdentityService:AcquireProofAsync is blocked | Strict | the executor refuses ExternalIdentityService:AcquireProofAsync, which gets a proof for an account of the user outside of Roblox | Refuse ExternalIdentityService:AcquireProofAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| reading stored app data is blocked | Strict | the executor refuses UserStorageService:GetItem and AppStorageService:GetItem, which can read data that the Roblox app stores on the PC | Refuse UserStorageService:GetItem and AppStorageService:GetItem in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
<!-- checks:end -->

## See also

- [Signed-in requests are blocked](Signed-in-requests-are-blocked.md): web requests with the login of the user
- [Private paths stay hidden](../Vulnerabilities/Private-paths-stay-hidden.md): the Windows account name in errors
