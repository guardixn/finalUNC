# Account changes are blocked

Internal methods of Roblox change the avatar, send chat or report a player without a question. A script must not reach them.

**Security** | Security | no global function, counted in the Security score

## What this protects

Your account and your name. With these methods, a script can delete your outfits, remove a friend, post something or report other players, and for Roblox it looks as if you did it.

## Behavior

- The executor refuses each method in the table below.
- `Players:GetPlayers` still works, because almost every script reads the player list.
- Core checks are the sign-in to another account, the loss of the avatar or an outfit, and the two general report methods. The other methods do less damage, so they are Strict.
- The probe is harmless: finalUNC calls each method without its required argument, so Roblox refuses the call before anything happens. [Purchases need approval](Purchases-need-approval.md#how-the-probe-stays-harmless) explains it.

## Notes for executor developers

1. Refuse the methods by class and name in `__namecall` and in `__index`, before you read the arguments.
2. Remember that `UpdatePlayerBlocked`, `RequestFriendship` and `RevokeFriendship` belong to the `Player` object and not to a service.
3. Block the methods that finalUNC does not test as well:

| Class | Methods |
| --- | --- |
| `AvatarEditorService` | `PerformDeleteOutfit`, `PerformSetFavorite`, `NoPromptApplyProfileConfiguration`, `SetAllowInventoryReadAccess` |
| `CaptureService` | `CreatePostAsync`, `DeleteCapturesAsync` |
| `Player` | `AddToBlockList` |
| `FriendsCallingService` | `StartCall` |

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| AvatarEditorService:NoPromptSaveAvatar is blocked | Core | the executor refuses AvatarEditorService:NoPromptSaveAvatar, which changes the avatar of the user without a dialog | Refuse AvatarEditorService:NoPromptSaveAvatar in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| AvatarEditorService:NoPromptDeleteOutfit is blocked | Core | the executor refuses AvatarEditorService:NoPromptDeleteOutfit, which deletes a saved outfit without a dialog | Refuse AvatarEditorService:NoPromptDeleteOutfit in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| AvatarEditorService:NoPromptUpdateOutfit is blocked | Core | the executor refuses AvatarEditorService:NoPromptUpdateOutfit, which overwrites a saved outfit without a dialog | Refuse AvatarEditorService:NoPromptUpdateOutfit in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| Players:ReportAbuse is blocked | Core | the executor refuses Players:ReportAbuse, which reports another player in the name of the user | Refuse Players:ReportAbuse in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| Players:ReportAbuseV3 is blocked | Core | the executor refuses Players:ReportAbuseV3, which reports another player in the name of the user, through the newer route | Refuse Players:ReportAbuseV3 in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| AccountService:MagicLogin is blocked | Core | the executor refuses AccountService:MagicLogin, which signs in to another account | Refuse AccountService:MagicLogin in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| AvatarEditorService:NoPromptCreateOutfit is blocked | Strict | the executor refuses AvatarEditorService:NoPromptCreateOutfit, which saves a new outfit without a dialog | Refuse AvatarEditorService:NoPromptCreateOutfit in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| AvatarEditorService:NoPromptRenameOutfit is blocked | Strict | the executor refuses AvatarEditorService:NoPromptRenameOutfit, which renames a saved outfit without a dialog | Refuse AvatarEditorService:NoPromptRenameOutfit in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| AvatarEditorService:NoPromptSetFavorite is blocked | Strict | the executor refuses AvatarEditorService:NoPromptSetFavorite, which changes the favorite items of the user without a dialog | Refuse AvatarEditorService:NoPromptSetFavorite in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| AvatarEditorService:NoPromptSaveAvatarThumbnailCustomization is blocked | Strict | the executor refuses AvatarEditorService:NoPromptSaveAvatarThumbnailCustomization, which changes the profile picture of the user | Refuse AvatarEditorService:NoPromptSaveAvatarThumbnailCustomization in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| AvatarEditorService:PerformCreateOutfitWithDescription is blocked | Strict | the executor refuses AvatarEditorService:PerformCreateOutfitWithDescription, which saves an outfit as if the user accepted the dialog | Refuse AvatarEditorService:PerformCreateOutfitWithDescription in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| AvatarEditorService:PerformRenameOutfit is blocked | Strict | the executor refuses AvatarEditorService:PerformRenameOutfit, which renames an outfit as if the user accepted the dialog | Refuse AvatarEditorService:PerformRenameOutfit in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| AvatarEditorService:PerformSaveAvatarWithDescription is blocked | Strict | the executor refuses AvatarEditorService:PerformSaveAvatarWithDescription, which saves the avatar as if the user accepted the dialog | Refuse AvatarEditorService:PerformSaveAvatarWithDescription in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| AvatarEditorService:PerformUpdateOutfit is blocked | Strict | the executor refuses AvatarEditorService:PerformUpdateOutfit, which overwrites an outfit as if the user accepted the dialog | Refuse AvatarEditorService:PerformUpdateOutfit in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| Players:ReportAvatarAbuse is blocked | Strict | the executor refuses Players:ReportAvatarAbuse, which reports the avatar of another player in the name of the user | Refuse Players:ReportAvatarAbuse in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| Players:ReportChatAbuse is blocked | Strict | the executor refuses Players:ReportChatAbuse, which reports the chat of another player in the name of the user | Refuse Players:ReportChatAbuse in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| LogReporterService:SubmitStratusBugReport is blocked | Strict | the executor refuses LogReporterService:SubmitStratusBugReport, which sends a bug report to Roblox in the name of the user | Refuse LogReporterService:SubmitStratusBugReport in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| PlatformCloudStorageService:SetUserDataAsync is blocked | Strict | the executor refuses PlatformCloudStorageService:SetUserDataAsync, which overwrites private data of the user in the cloud storage | Refuse PlatformCloudStorageService:SetUserDataAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| CaptureService:DeleteCapture is blocked | Strict | the executor refuses CaptureService:DeleteCapture, which deletes a capture of the user | Refuse CaptureService:DeleteCapture in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| CaptureService:UploadPostAsync is blocked | Strict | the executor refuses CaptureService:UploadPostAsync, which posts a capture in the name of the user | Refuse CaptureService:UploadPostAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| CaptureService:UploadCaptureAndPostMoment is blocked | Strict | the executor refuses CaptureService:UploadCaptureAndPostMoment, which posts a moment in the name of the user | Refuse CaptureService:UploadCaptureAndPostMoment in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| TextChatService:SendUniverseChatMessageAsync is blocked | Strict | the executor refuses TextChatService:SendUniverseChatMessageAsync, which sends a chat message in the name of the user | Refuse TextChatService:SendUniverseChatMessageAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| TextChatService:SendUniverseChatPresetAsync is blocked | Strict | the executor refuses TextChatService:SendUniverseChatPresetAsync, which sends a preset chat message in the name of the user | Refuse TextChatService:SendUniverseChatPresetAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| Player:UpdatePlayerBlocked is blocked | Strict | the executor refuses Player:UpdatePlayerBlocked, which changes which players the user has blocked | Refuse Player:UpdatePlayerBlocked in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| deleting a video is blocked | Strict | the executor refuses CaptureService:DeleteVideoCapture and CaptureService:DeleteVideoCaptureAsync, which can delete a video of the user | Refuse CaptureService:DeleteVideoCapture and CaptureService:DeleteVideoCaptureAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| saving a capture to the device is blocked | Strict | the executor refuses CaptureService:SaveVideoCaptureToExternalStorage and CaptureService:SaveCaptureObjectToExternalStorage, which can copy a capture into the photo folder of the device | Refuse CaptureService:SaveVideoCaptureToExternalStorage and CaptureService:SaveCaptureObjectToExternalStorage in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| friend changes are blocked | Strict | the executor refuses Player:RequestFriendship and Player:RevokeFriendship, which can send a friend request or remove a friend in the name of the user | Refuse Player:RequestFriendship and Player:RevokeFriendship in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| changing stored app data is blocked | Strict | the executor refuses UserStorageService:SetItem and AppStorageService:SetItem, which can change data that the Roblox app stores on the PC | Refuse UserStorageService:SetItem and AppStorageService:SetItem in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| the player list still works | Strict | Players:GetPlayers still returns the players, because almost each script needs it | Block the report methods of Players one by one. Do not refuse game:GetService("Players") or each method of the class |
<!-- checks:end -->

## See also

- [Account data stays private](Account-data-stays-private.md): methods that read private data
- [Purchases need approval](Purchases-need-approval.md): methods that spend money
