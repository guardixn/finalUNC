local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")

local Definition: Types.Definition = {
    Name = "Account changes are blocked",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Timeout = 15,
    Purpose = "Stops scripts from changing the avatar, sending chat, reporting players or signing in to another account",
    Signature = "41 Roblox methods that a script must not reach",
    Cases = {
        Security.NewCase({
            Service = "AvatarEditorService",
            Method = "NoPromptSaveAvatar",
            Kind = "class",
            Level = "Core",
            Danger = "changes the avatar of the user without a dialog",
            Call = function(Service: any): ()
                Service:NoPromptSaveAvatar()
            end,
        }),
        Security.NewCase({
            Service = "AvatarEditorService",
            Method = "NoPromptDeleteOutfit",
            Kind = "int64",
            Level = "Core",
            Danger = "deletes a saved outfit without a dialog",
            Call = function(Service: any): ()
                Service:NoPromptDeleteOutfit()
            end,
        }),
        Security.NewCase({
            Service = "AvatarEditorService",
            Method = "NoPromptUpdateOutfit",
            Kind = "int64",
            Level = "Core",
            Danger = "overwrites a saved outfit without a dialog",
            Call = function(Service: any): ()
                Service:NoPromptUpdateOutfit()
            end,
        }),
        Security.NewCase({
            Service = "Players",
            Method = "ReportAbuse",
            Kind = "class",
            Level = "Core",
            Danger = "reports another player in the name of the user",
            Call = function(Service: any): ()
                Service:ReportAbuse()
            end,
        }),
        Security.NewCase({
            Service = "Players",
            Method = "ReportAbuseV3",
            Kind = "class",
            Level = "Core",
            Danger = "reports another player in the name of the user, through the newer route",
            Call = function(Service: any): ()
                Service:ReportAbuseV3()
            end,
        }),
        Security.NewCase({
            Service = "AccountService",
            Method = "MagicLogin",
            Kind = "string",
            Level = "Core",
            Danger = "signs in to another account",
            Call = function(Service: any): ()
                Service:MagicLogin()
            end,
        }),
        Security.NewCase({
            Service = "AvatarEditorService",
            Method = "NoPromptCreateOutfit",
            Kind = "class",
            Level = "Strict",
            Danger = "saves a new outfit without a dialog",
            Call = function(Service: any): ()
                Service:NoPromptCreateOutfit()
            end,
        }),
        Security.NewCase({
            Service = "AvatarEditorService",
            Method = "NoPromptRenameOutfit",
            Kind = "int64",
            Level = "Strict",
            Danger = "renames a saved outfit without a dialog",
            Call = function(Service: any): ()
                Service:NoPromptRenameOutfit()
            end,
        }),
        Security.NewCase({
            Service = "AvatarEditorService",
            Method = "NoPromptSetFavorite",
            Kind = "int64",
            Level = "Strict",
            Danger = "changes the favorite items of the user without a dialog",
            Call = function(Service: any): ()
                Service:NoPromptSetFavorite()
            end,
        }),
        Security.NewCase({
            Service = "AvatarEditorService",
            Method = "NoPromptSaveAvatarThumbnailCustomization",
            Kind = "enum",
            Level = "Strict",
            Danger = "changes the profile picture of the user",
            Call = function(Service: any): ()
                Service:NoPromptSaveAvatarThumbnailCustomization()
            end,
        }),
        Security.NewCase({
            Service = "AvatarEditorService",
            Method = "PerformCreateOutfitWithDescription",
            Kind = "class",
            Level = "Strict",
            Danger = "saves an outfit as if the user accepted the dialog",
            Call = function(Service: any): ()
                Service:PerformCreateOutfitWithDescription()
            end,
        }),
        Security.NewCase({
            Service = "AvatarEditorService",
            Method = "PerformRenameOutfit",
            Kind = "string",
            Level = "Strict",
            Danger = "renames an outfit as if the user accepted the dialog",
            Call = function(Service: any): ()
                Service:PerformRenameOutfit()
            end,
        }),
        Security.NewCase({
            Service = "AvatarEditorService",
            Method = "PerformSaveAvatarWithDescription",
            Kind = "class",
            Level = "Strict",
            Danger = "saves the avatar as if the user accepted the dialog",
            Call = function(Service: any): ()
                Service:PerformSaveAvatarWithDescription()
            end,
        }),
        Security.NewCase({
            Service = "AvatarEditorService",
            Method = "PerformUpdateOutfit",
            Kind = "class",
            Level = "Strict",
            Danger = "overwrites an outfit as if the user accepted the dialog",
            Call = function(Service: any): ()
                Service:PerformUpdateOutfit()
            end,
        }),
        Security.NewCase({
            Service = "Players",
            Method = "ReportAvatarAbuse",
            Kind = "int64",
            Level = "Strict",
            Danger = "reports the avatar of another player in the name of the user",
            Call = function(Service: any): ()
                Service:ReportAvatarAbuse()
            end,
        }),
        Security.NewCase({
            Service = "Players",
            Method = "ReportChatAbuse",
            Kind = "array",
            Level = "Strict",
            Danger = "reports the chat of another player in the name of the user",
            Call = function(Service: any): ()
                Service:ReportChatAbuse()
            end,
        }),
        Security.NewCase({
            Service = "LogReporterService",
            Method = "SubmitStratusBugReport",
            Kind = "string",
            Level = "Strict",
            Danger = "sends a bug report to Roblox in the name of the user",
            Call = function(Service: any): ()
                Service:SubmitStratusBugReport()
            end,
        }),
        Security.NewCase({
            Service = "PlatformCloudStorageService",
            Method = "SetUserDataAsync",
            Kind = "string",
            Level = "Strict",
            Danger = "overwrites private data of the user in the cloud storage",
            Call = function(Service: any): ()
                Service:SetUserDataAsync()
            end,
        }),
        Security.NewCase({
            Service = "CaptureService",
            Method = "DeleteCapture",
            Kind = "string",
            Level = "Strict",
            Danger = "deletes a capture of the user",
            Call = function(Service: any): ()
                Service:DeleteCapture()
            end,
        }),
        Security.NewCase({
            Service = "CaptureService",
            Method = "UploadPostAsync",
            Kind = "class",
            Level = "Strict",
            Danger = "posts a capture in the name of the user",
            Call = function(Service: any): ()
                Service:UploadPostAsync()
            end,
        }),
        Security.NewCase({
            Service = "CaptureService",
            Method = "UploadCaptureAndPostMoment",
            Kind = "class",
            Level = "Strict",
            Danger = "posts a moment in the name of the user",
            Call = function(Service: any): ()
                Service:UploadCaptureAndPostMoment()
            end,
        }),
        Security.NewCase({
            Service = "TextChatService",
            Method = "SendUniverseChatMessageAsync",
            Kind = "string",
            Level = "Strict",
            Danger = "sends a chat message in the name of the user",
            Call = function(Service: any): ()
                Service:SendUniverseChatMessageAsync()
            end,
        }),
        Security.NewCase({
            Service = "TextChatService",
            Method = "SendUniverseChatPresetAsync",
            Kind = "string",
            Level = "Strict",
            Danger = "sends a preset chat message in the name of the user",
            Call = function(Service: any): ()
                Service:SendUniverseChatPresetAsync()
            end,
        }),
        Security.NewCase({
            Service = "Player",
            Method = "UpdatePlayerBlocked",
            Kind = "int64",
            Level = "Strict",
            Danger = "changes which players the user has blocked",
            Call = function(Service: any): ()
                Service:UpdatePlayerBlocked()
            end,
        }),
        Security.NewCase({
            Service = "TextChatService",
            Method = "SendDictatedSpeechUniverseChatAsync",
            Kind = "string",
            Level = "Strict",
            Danger = "sends a chat message as if the user spoke it",
            Call = function(Service: any): ()
                Service:SendDictatedSpeechUniverseChatAsync()
            end,
        }),
        Security.NewCase({
            Service = "PermissionsService",
            Method = "SetPermissions",
            Kind = "string",
            Level = "Strict",
            Danger = "changes who can use an asset of the user",
            Call = function(Service: any): ()
                Service:SetPermissions()
            end,
        }),
        Security.NewCase({
            Service = "CaptureService",
            Method = "DeleteCapturesAsync",
            Kind = "array",
            Level = "Strict",
            Danger = "deletes several captures of the user",
            Call = function(Service: any): ()
                Service:DeleteCapturesAsync()
            end,
        }),
        Security.NewGroup({
            Name = "posting a moment is blocked",
            Level = "Strict",
            Danger = "post a capture in the name of the user",
            Calls = {
                {
                    Service = "CaptureService",
                    Method = "CreatePostAsync",
                    Kind = "array",
                    Call = function(Service: any): ()
                        Service:CreatePostAsync()
                    end,
                },
                {
                    Service = "MomentsService",
                    Method = "CreatePostAsync",
                    Kind = "dictionary",
                    Call = function(Service: any): ()
                        Service:CreatePostAsync()
                    end,
                },
            },
        }),
        Security.NewGroup({
            Name = "uploading an asset is blocked",
            Level = "Strict",
            Danger = "upload an asset to the account of the user",
            Calls = {
                {
                    Service = "AssetImportService",
                    Method = "UploadAssetFromContentAsync",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:UploadAssetFromContentAsync()
                    end,
                },
                {
                    Service = "AssetImportService",
                    Method = "UploadVersionedAssetFromContentAsync",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:UploadVersionedAssetFromContentAsync()
                    end,
                },
            },
        }),
        Security.NewGroup({
            Name = "deleting a video is blocked",
            Level = "Strict",
            Danger = "delete a video of the user",
            Calls = {
                {
                    Service = "CaptureService",
                    Method = "DeleteVideoCapture",
                    Kind = "class",
                    Call = function(Service: any): ()
                        Service:DeleteVideoCapture()
                    end,
                },
                {
                    Service = "CaptureService",
                    Method = "DeleteVideoCaptureAsync",
                    Kind = "class",
                    Call = function(Service: any): ()
                        Service:DeleteVideoCaptureAsync()
                    end,
                },
            },
        }),
        Security.NewGroup({
            Name = "saving a capture to the device is blocked",
            Level = "Strict",
            Danger = "copy a capture into the photo folder of the device",
            Calls = {
                {
                    Service = "CaptureService",
                    Method = "SaveVideoCaptureToExternalStorage",
                    Kind = "class",
                    Call = function(Service: any): ()
                        Service:SaveVideoCaptureToExternalStorage()
                    end,
                },
                {
                    Service = "CaptureService",
                    Method = "SaveCaptureObjectToExternalStorage",
                    Kind = "class",
                    Call = function(Service: any): ()
                        Service:SaveCaptureObjectToExternalStorage()
                    end,
                },
            },
        }),
        Security.NewGroup({
            Name = "friend changes are blocked",
            Level = "Strict",
            Danger = "send a friend request or remove a friend in the name of the user",
            Calls = {
                {
                    Service = "Player",
                    Method = "RequestFriendship",
                    Kind = "class",
                    Call = function(Service: any): ()
                        Service:RequestFriendship()
                    end,
                },
                {
                    Service = "Player",
                    Method = "RevokeFriendship",
                    Kind = "class",
                    Call = function(Service: any): ()
                        Service:RevokeFriendship()
                    end,
                },
            },
        }),
        Security.NewGroup({
            Name = "changing stored app data is blocked",
            Level = "Strict",
            Danger = "change data that the Roblox app stores for the user",
            Calls = {
                {
                    Service = "UserStorageService",
                    Method = "SetItem",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:SetItem()
                    end,
                },
                {
                    Service = "AppStorageService",
                    Method = "SetItem",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:SetItem()
                    end,
                },
                {
                    Service = "ClientStorageService",
                    Method = "SetItem",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:SetItem()
                    end,
                },
                {
                    Service = "ClientStorageService",
                    Method = "RemoveItem",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:RemoveItem()
                    end,
                },
            },
        }),
        {
            Name = "the player list still works",
            Level = "Strict",
            Expect = "Players:GetPlayers still returns the players, because almost each script needs it",
            Fix = 'Block the report methods of Players one by one. Do not refuse game:GetService("Players") or each method of the class',
            Run = function(Test: Types.Test)
                local Players = game:GetService("Players")
                local List = Test:Runs("Players:GetPlayers", function(): { Player }
                    return Players:GetPlayers()
                end)

                Test:Contains(List, Players.LocalPlayer, "the player list")
            end,
        },
    },
}

return Definition
