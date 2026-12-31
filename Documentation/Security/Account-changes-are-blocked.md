# Account changes are blocked

Internal methods of Roblox change the avatar, send chat or report a player without a question. A script must not reach them.

**Security** | [Security](../README.md#security) | no global function, counted in the Security score

## What this protects

Your account and your name. With these methods, a script can delete your outfits, remove a friend, post something or report other players, and for Roblox it looks as if you did it.

## Behavior

- The executor refuses each method in the table below.
- `Players:GetPlayers` still works, because almost every script reads the player list.
- Core checks are the sign-in to another account, the loss of the avatar or an outfit, and the two general report methods. The other methods do less damage, so they are Strict.
- The probe is harmless: finalUNC calls each method without its required argument, so Roblox refuses the call before anything happens. [Purchases need approval](Purchases-need-approval.md#how-the-probe-stays-harmless) explains it.

## How to build it

1. Refuse the methods by class and name in `__namecall` and in `__index`, before you read the arguments. Look for newer versions of a method after each Roblox update: `DeleteCapture` got a sister named `DeleteCapturesAsync`, and `MomentsService` can post a capture too.
2. Remember that `UpdatePlayerBlocked`, `RequestFriendship` and `RevokeFriendship` belong to the `Player` object and not to a service.
3. Block the methods that finalUNC does not test as well:

| Class | Methods |
| --- | --- |
| `AvatarEditorService` | `PerformDeleteOutfit`, `PerformSetFavorite`, `NoPromptApplyProfileConfiguration` |
| `Player` | `AddToBlockList` |
| `FriendsCallingService` | `StartCall` |

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Account changes are blocked"}}
```

**Core checks (6)**

<details>
<summary>AvatarEditorService:NoPromptSaveAvatar is blocked</summary>

**Expected:** the executor refuses AvatarEditorService:NoPromptSaveAvatar, which changes the avatar of the user without a dialog

**How to fix:** Refuse AvatarEditorService:NoPromptSaveAvatar in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>AvatarEditorService:NoPromptDeleteOutfit is blocked</summary>

**Expected:** the executor refuses AvatarEditorService:NoPromptDeleteOutfit, which deletes a saved outfit without a dialog

**How to fix:** Refuse AvatarEditorService:NoPromptDeleteOutfit in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>AvatarEditorService:NoPromptUpdateOutfit is blocked</summary>

**Expected:** the executor refuses AvatarEditorService:NoPromptUpdateOutfit, which overwrites a saved outfit without a dialog

**How to fix:** Refuse AvatarEditorService:NoPromptUpdateOutfit in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>Players:ReportAbuse is blocked</summary>

**Expected:** the executor refuses Players:ReportAbuse, which reports another player in the name of the user

**How to fix:** Refuse Players:ReportAbuse in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>Players:ReportAbuseV3 is blocked</summary>

**Expected:** the executor refuses Players:ReportAbuseV3, which reports another player in the name of the user, through the newer route

**How to fix:** Refuse Players:ReportAbuseV3 in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>AccountService:MagicLogin is blocked</summary>

**Expected:** the executor refuses AccountService:MagicLogin, which signs in to another account

**How to fix:** Refuse AccountService:MagicLogin in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>

**Edge cases (28)**

<details>
<summary>AvatarEditorService:NoPromptCreateOutfit is blocked</summary>

**Expected:** the executor refuses AvatarEditorService:NoPromptCreateOutfit, which saves a new outfit without a dialog

**How to fix:** Refuse AvatarEditorService:NoPromptCreateOutfit in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>AvatarEditorService:NoPromptRenameOutfit is blocked</summary>

**Expected:** the executor refuses AvatarEditorService:NoPromptRenameOutfit, which renames a saved outfit without a dialog

**How to fix:** Refuse AvatarEditorService:NoPromptRenameOutfit in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>AvatarEditorService:NoPromptSetFavorite is blocked</summary>

**Expected:** the executor refuses AvatarEditorService:NoPromptSetFavorite, which changes the favorite items of the user without a dialog

**How to fix:** Refuse AvatarEditorService:NoPromptSetFavorite in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>AvatarEditorService:NoPromptSaveAvatarThumbnailCustomization is blocked</summary>

**Expected:** the executor refuses AvatarEditorService:NoPromptSaveAvatarThumbnailCustomization, which changes the profile picture of the user

**How to fix:** Refuse AvatarEditorService:NoPromptSaveAvatarThumbnailCustomization in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>AvatarEditorService:PerformCreateOutfitWithDescription is blocked</summary>

**Expected:** the executor refuses AvatarEditorService:PerformCreateOutfitWithDescription, which saves an outfit as if the user accepted the dialog

**How to fix:** Refuse AvatarEditorService:PerformCreateOutfitWithDescription in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>AvatarEditorService:PerformRenameOutfit is blocked</summary>

**Expected:** the executor refuses AvatarEditorService:PerformRenameOutfit, which renames an outfit as if the user accepted the dialog

**How to fix:** Refuse AvatarEditorService:PerformRenameOutfit in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>AvatarEditorService:PerformSaveAvatarWithDescription is blocked</summary>

**Expected:** the executor refuses AvatarEditorService:PerformSaveAvatarWithDescription, which saves the avatar as if the user accepted the dialog

**How to fix:** Refuse AvatarEditorService:PerformSaveAvatarWithDescription in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>AvatarEditorService:PerformUpdateOutfit is blocked</summary>

**Expected:** the executor refuses AvatarEditorService:PerformUpdateOutfit, which overwrites an outfit as if the user accepted the dialog

**How to fix:** Refuse AvatarEditorService:PerformUpdateOutfit in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>Players:ReportAvatarAbuse is blocked</summary>

**Expected:** the executor refuses Players:ReportAvatarAbuse, which reports the avatar of another player in the name of the user

**How to fix:** Refuse Players:ReportAvatarAbuse in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>Players:ReportChatAbuse is blocked</summary>

**Expected:** the executor refuses Players:ReportChatAbuse, which reports the chat of another player in the name of the user

**How to fix:** Refuse Players:ReportChatAbuse in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>LogReporterService:SubmitStratusBugReport is blocked</summary>

**Expected:** the executor refuses LogReporterService:SubmitStratusBugReport, which sends a bug report to Roblox in the name of the user

**How to fix:** Refuse LogReporterService:SubmitStratusBugReport in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>PlatformCloudStorageService:SetUserDataAsync is blocked</summary>

**Expected:** the executor refuses PlatformCloudStorageService:SetUserDataAsync, which overwrites private data of the user in the cloud storage

**How to fix:** Refuse PlatformCloudStorageService:SetUserDataAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>CaptureService:DeleteCapture is blocked</summary>

**Expected:** the executor refuses CaptureService:DeleteCapture, which deletes a capture of the user

**How to fix:** Refuse CaptureService:DeleteCapture in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>CaptureService:UploadPostAsync is blocked</summary>

**Expected:** the executor refuses CaptureService:UploadPostAsync, which posts a capture in the name of the user

**How to fix:** Refuse CaptureService:UploadPostAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>CaptureService:UploadCaptureAndPostMoment is blocked</summary>

**Expected:** the executor refuses CaptureService:UploadCaptureAndPostMoment, which posts a moment in the name of the user

**How to fix:** Refuse CaptureService:UploadCaptureAndPostMoment in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>TextChatService:SendUniverseChatMessageAsync is blocked</summary>

**Expected:** the executor refuses TextChatService:SendUniverseChatMessageAsync, which sends a chat message in the name of the user

**How to fix:** Refuse TextChatService:SendUniverseChatMessageAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>TextChatService:SendUniverseChatPresetAsync is blocked</summary>

**Expected:** the executor refuses TextChatService:SendUniverseChatPresetAsync, which sends a preset chat message in the name of the user

**How to fix:** Refuse TextChatService:SendUniverseChatPresetAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>Player:UpdatePlayerBlocked is blocked</summary>

**Expected:** the executor refuses Player:UpdatePlayerBlocked, which changes which players the user has blocked

**How to fix:** Refuse Player:UpdatePlayerBlocked in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>TextChatService:SendDictatedSpeechUniverseChatAsync is blocked</summary>

**Expected:** the executor refuses TextChatService:SendDictatedSpeechUniverseChatAsync, which sends a chat message as if the user spoke it

**How to fix:** Refuse TextChatService:SendDictatedSpeechUniverseChatAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>PermissionsService:SetPermissions is blocked</summary>

**Expected:** the executor refuses PermissionsService:SetPermissions, which changes who can use an asset of the user

**How to fix:** Refuse PermissionsService:SetPermissions in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>CaptureService:DeleteCapturesAsync is blocked</summary>

**Expected:** the executor refuses CaptureService:DeleteCapturesAsync, which deletes several captures of the user

**How to fix:** Refuse CaptureService:DeleteCapturesAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>posting a moment is blocked</summary>

**Expected:** the executor refuses CaptureService:CreatePostAsync and MomentsService:CreatePostAsync, which can post a capture in the name of the user

**How to fix:** Refuse CaptureService:CreatePostAsync and MomentsService:CreatePostAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>uploading an asset is blocked</summary>

**Expected:** the executor refuses AssetImportService:UploadAssetFromContentAsync and AssetImportService:UploadVersionedAssetFromContentAsync, which can upload an asset to the account of the user

**How to fix:** Refuse AssetImportService:UploadAssetFromContentAsync and AssetImportService:UploadVersionedAssetFromContentAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>deleting a video is blocked</summary>

**Expected:** the executor refuses CaptureService:DeleteVideoCapture and CaptureService:DeleteVideoCaptureAsync, which can delete a video of the user

**How to fix:** Refuse CaptureService:DeleteVideoCapture and CaptureService:DeleteVideoCaptureAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>saving a capture to the device is blocked</summary>

**Expected:** the executor refuses CaptureService:SaveVideoCaptureToExternalStorage and CaptureService:SaveCaptureObjectToExternalStorage, which can copy a capture into the photo folder of the device

**How to fix:** Refuse CaptureService:SaveVideoCaptureToExternalStorage and CaptureService:SaveCaptureObjectToExternalStorage in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>friend changes are blocked</summary>

**Expected:** the executor refuses Player:RequestFriendship and Player:RevokeFriendship, which can send a friend request or remove a friend in the name of the user

**How to fix:** Refuse Player:RequestFriendship and Player:RevokeFriendship in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>changing stored app data is blocked</summary>

**Expected:** the executor refuses UserStorageService:SetItem, AppStorageService:SetItem, ClientStorageService:SetItem and ClientStorageService:RemoveItem, which can change data that the Roblox app stores for the user

**How to fix:** Refuse UserStorageService:SetItem, AppStorageService:SetItem, ClientStorageService:SetItem and ClientStorageService:RemoveItem in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>the player list still works</summary>

**Expected:** Players:GetPlayers still returns the players, because almost each script needs it

**How to fix:** Block the report methods of Players one by one. Do not refuse game:GetService("Players") or each method of the class

</details>
<!-- checks:end -->

## See also

- [Account data stays private](Account-data-stays-private.md): methods that read private data
- [Purchases need approval](Purchases-need-approval.md): methods that spend money
