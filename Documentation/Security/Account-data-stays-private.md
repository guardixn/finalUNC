# Account data stays private

Some internal methods return device tokens, stored app data, payment details or captures. A script must not get this data.

**Security** | [Security](../README.md#security) | no global function, counted in the Security score

## What this protects

Your private data. A script can send everything that it reads to its author. A device token can also help somebody to act as your PC.

## Behavior

- The executor refuses each method in the table below.
- The probe is harmless: finalUNC calls each method without its required argument, so Roblox refuses the call before anything happens. [Purchases need approval](Purchases-need-approval.md#how-the-probe-stays-harmless) explains it.
- A game asks for your inventory with `PromptAllowInventoryReadAccess`, and you see a dialog. `SetAllowInventoryReadAccess` is the answer that Roblox gives after your click, so a script that calls it skips the dialog.
- The most sensitive methods have no required argument, so a call would really run. finalUNC never calls them, and the score does not contain them. The list is below.

## How to build it

1. Refuse `AccountService`, `ExternalIdentityService`, `UserStorageService`, `AppStorageService`, `ClientStorageService` and `PlatformCloudStorageService` as a whole. No game script needs them.
2. Block single methods of the services that scripts do need, such as `CaptureService` and `MarketplaceService`.
3. Block the methods that finalUNC does not call too:

| Class | Methods |
| --- | --- |
| `AccountService` | `GetCredentialsHeaders`, `GetDeviceAccessToken` |
| `BrowserService` | `CopyAuthCookieFromBrowserToEngine` |
| `MarketplaceService` | `GetRobuxBalance` |
| `CaptureService` | `RetrieveCaptures`, `SaveScreenshotCapture`, `GetCaptureFilePathAsync` |
| `CoreGui` | `TakeScreenshot`, `ToggleRecording` |
| `UserInputService` | `GetPasteText` |

> [!IMPORTANT]
> finalUNC cannot tell you if the methods in this table are blocked. Test them yourself with a test account.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Account data stays private"}}
```

**Core checks (1)**

<details>
<summary>device tokens are blocked</summary>

**Expected:** the executor refuses AccountService:GetDeviceIntegrityToken and AccountService:GetDeviceIntegrityTokenYield, which can make a token that proves the identity of the device

**How to fix:** Refuse AccountService:GetDeviceIntegrityToken and AccountService:GetDeviceIntegrityTokenYield in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>

**Edge cases (8)**

<details>
<summary>PlatformCloudStorageService:GetUserDataAsync is blocked</summary>

**Expected:** the executor refuses PlatformCloudStorageService:GetUserDataAsync, which reads private data of the user from the cloud storage

**How to fix:** Refuse PlatformCloudStorageService:GetUserDataAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MarketplaceService:GetUserSubscriptionDetailsInternalAsync is blocked</summary>

**Expected:** the executor refuses MarketplaceService:GetUserSubscriptionDetailsInternalAsync, which reads the payment details of a subscription

**How to fix:** Refuse MarketplaceService:GetUserSubscriptionDetailsInternalAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>CaptureService:GetCaptureUploadDataAsync is blocked</summary>

**Expected:** the executor refuses CaptureService:GetCaptureUploadDataAsync, which reads the data of a screenshot or a video of the user

**How to fix:** Refuse CaptureService:GetCaptureUploadDataAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>CaptureService:SaveCaptureToExternalStorage is blocked</summary>

**Expected:** the executor refuses CaptureService:SaveCaptureToExternalStorage, which copies a capture into the photo folder of the device

**How to fix:** Refuse CaptureService:SaveCaptureToExternalStorage in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>ExternalIdentityService:AcquireProofAsync is blocked</summary>

**Expected:** the executor refuses ExternalIdentityService:AcquireProofAsync, which gets a proof for an account of the user outside of Roblox

**How to fix:** Refuse ExternalIdentityService:AcquireProofAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>AvatarEditorService:SetAllowInventoryReadAccess is blocked</summary>

**Expected:** the executor refuses AvatarEditorService:SetAllowInventoryReadAccess, which lets the game read the inventory as if the user accepted the dialog

**How to fix:** Refuse AvatarEditorService:SetAllowInventoryReadAccess in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>CaptureService:SaveCapturesToExternalStorageAsync is blocked</summary>

**Expected:** the executor refuses CaptureService:SaveCapturesToExternalStorageAsync, which copies several captures into the photo folder of the device

**How to fix:** Refuse CaptureService:SaveCapturesToExternalStorageAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>reading stored app data is blocked</summary>

**Expected:** the executor refuses UserStorageService:GetItem, AppStorageService:GetItem and ClientStorageService:GetItem, which can read data that the Roblox app stores for the user

**How to fix:** Refuse UserStorageService:GetItem, AppStorageService:GetItem and ClientStorageService:GetItem in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<!-- checks:end -->

## See also

- [Signed-in requests are blocked](Signed-in-requests-are-blocked.md): web requests with the login of the user
- [Private paths stay hidden](../Vulnerabilities/Private-paths-stay-hidden.md): the Windows account name in errors
