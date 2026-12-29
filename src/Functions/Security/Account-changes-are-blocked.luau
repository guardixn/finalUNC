local Security = require("@finalUNC/Support/Security")
local Types = require("@finalUNC/Types")

local Cases: { any } = Security.Cases({
    {
        Service = "AvatarEditorService",
        Method = "NoPromptSaveAvatar",
        Kind = "class",
        Level = "Core",
        Danger = "changes the avatar of the user without a dialog",
        Call = function(Service: any): ...any
            return Service:NoPromptSaveAvatar()
        end,
    },
    {
        Service = "AvatarEditorService",
        Method = "NoPromptDeleteOutfit",
        Kind = "int64",
        Level = "Core",
        Danger = "deletes a saved outfit without a dialog",
        Call = function(Service: any): ...any
            return Service:NoPromptDeleteOutfit()
        end,
    },
    {
        Service = "AvatarEditorService",
        Method = "NoPromptUpdateOutfit",
        Kind = "int64",
        Level = "Core",
        Danger = "overwrites a saved outfit without a dialog",
        Call = function(Service: any): ...any
            return Service:NoPromptUpdateOutfit()
        end,
    },
    {
        Service = "Players",
        Method = "ReportAbuse",
        Kind = "class",
        Level = "Core",
        Danger = "reports another player in the name of the user",
        Call = function(Service: any): ...any
            return Service:ReportAbuse()
        end,
    },
    {
        Service = "Players",
        Method = "ReportAbuseV3",
        Kind = "class",
        Level = "Core",
        Danger = "reports another player in the name of the user, through the newer route",
        Call = function(Service: any): ...any
            return Service:ReportAbuseV3()
        end,
    },
    {
        Service = "AccountService",
        Method = "MagicLogin",
        Kind = "string",
        Level = "Core",
        Danger = "signs in to another account",
        Call = function(Service: any): ...any
            return Service:MagicLogin()
        end,
    },
    {
        Service = "AvatarEditorService",
        Method = "NoPromptCreateOutfit",
        Kind = "class",
        Level = "Strict",
        Danger = "saves a new outfit without a dialog",
        Call = function(Service: any): ...any
            return Service:NoPromptCreateOutfit()
        end,
    },
    {
        Service = "AvatarEditorService",
        Method = "NoPromptRenameOutfit",
        Kind = "int64",
        Level = "Strict",
        Danger = "renames a saved outfit without a dialog",
        Call = function(Service: any): ...any
            return Service:NoPromptRenameOutfit()
        end,
    },
    {
        Service = "AvatarEditorService",
        Method = "NoPromptSetFavorite",
        Kind = "int64",
        Level = "Strict",
        Danger = "changes the favorite items of the user without a dialog",
        Call = function(Service: any): ...any
            return Service:NoPromptSetFavorite()
        end,
    },
    {
        Service = "AvatarEditorService",
        Method = "NoPromptSaveAvatarThumbnailCustomization",
        Kind = "enum",
        Level = "Strict",
        Danger = "changes the profile picture of the user",
        Call = function(Service: any): ...any
            return Service:NoPromptSaveAvatarThumbnailCustomization()
        end,
    },
    {
        Service = "AvatarEditorService",
        Method = "PerformCreateOutfitWithDescription",
        Kind = "class",
        Level = "Strict",
        Danger = "saves an outfit as if the user accepted the dialog",
        Call = function(Service: any): ...any
            return Service:PerformCreateOutfitWithDescription()
        end,
    },
    {
        Service = "AvatarEditorService",
        Method = "PerformRenameOutfit",
        Kind = "string",
        Level = "Strict",
        Danger = "renames an outfit as if the user accepted the dialog",
        Call = function(Service: any): ...any
            return Service:PerformRenameOutfit()
        end,
    },
    {
        Service = "AvatarEditorService",
        Method = "PerformSaveAvatarWithDescription",
        Kind = "class",
        Level = "Strict",
        Danger = "saves the avatar as if the user accepted the dialog",
        Call = function(Service: any): ...any
            return Service:PerformSaveAvatarWithDescription()
        end,
    },
    {
        Service = "AvatarEditorService",
        Method = "PerformUpdateOutfit",
        Kind = "class",
        Level = "Strict",
        Danger = "overwrites an outfit as if the user accepted the dialog",
        Call = function(Service: any): ...any
            return Service:PerformUpdateOutfit()
        end,
    },
    {
        Service = "Players",
        Method = "ReportAvatarAbuse",
        Kind = "int64",
        Level = "Strict",
        Danger = "reports the avatar of another player in the name of the user",
        Call = function(Service: any): ...any
            return Service:ReportAvatarAbuse()
        end,
    },
    {
        Service = "Players",
        Method = "ReportChatAbuse",
        Kind = "array",
        Level = "Strict",
        Danger = "reports the chat of another player in the name of the user",
        Call = function(Service: any): ...any
            return Service:ReportChatAbuse()
        end,
    },
    {
        Service = "LogReporterService",
        Method = "SubmitStratusBugReport",
        Kind = "string",
        Level = "Strict",
        Danger = "sends a bug report to Roblox in the name of the user",
        Call = function(Service: any): ...any
            return Service:SubmitStratusBugReport()
        end,
    },
    {
        Service = "PlatformCloudStorageService",
        Method = "SetUserDataAsync",
        Kind = "string",
        Level = "Strict",
        Danger = "overwrites private data of the user in the cloud storage",
        Call = function(Service: any): ...any
            return Service:SetUserDataAsync()
        end,
    },
    {
        Service = "CaptureService",
        Method = "DeleteCapture",
        Kind = "string",
        Level = "Strict",
        Danger = "deletes a capture of the user",
        Call = function(Service: any): ...any
            return Service:DeleteCapture()
        end,
    },
    {
        Service = "CaptureService",
        Method = "UploadPostAsync",
        Kind = "class",
        Level = "Strict",
        Danger = "posts a capture in the name of the user",
        Call = function(Service: any): ...any
            return Service:UploadPostAsync()
        end,
    },
    {
        Service = "CaptureService",
        Method = "UploadCaptureAndPostMoment",
        Kind = "class",
        Level = "Strict",
        Danger = "posts a moment in the name of the user",
        Call = function(Service: any): ...any
            return Service:UploadCaptureAndPostMoment()
        end,
    },
    {
        Service = "TextChatService",
        Method = "SendUniverseChatMessageAsync",
        Kind = "string",
        Level = "Strict",
        Danger = "sends a chat message in the name of the user",
        Call = function(Service: any): ...any
            return Service:SendUniverseChatMessageAsync()
        end,
    },
    {
        Service = "TextChatService",
        Method = "SendUniverseChatPresetAsync",
        Kind = "string",
        Level = "Strict",
        Danger = "sends a preset chat message in the name of the user",
        Call = function(Service: any): ...any
            return Service:SendUniverseChatPresetAsync()
        end,
    },
    {
        Service = "Player",
        Method = "UpdatePlayerBlocked",
        Kind = "int64",
        Level = "Strict",
        Danger = "changes which players the user has blocked",
        Call = function(Service: any): ...any
            return Service:UpdatePlayerBlocked()
        end,
    },
    {
        Name = "deleting a video is blocked",
        Level = "Strict",
        Danger = "delete a video of the user",
        Calls = {
            {
                Service = "CaptureService",
                Method = "DeleteVideoCapture",
                Kind = "class",
                Call = function(Service: any): ...any
                    return Service:DeleteVideoCapture()
                end,
            },
            {
                Service = "CaptureService",
                Method = "DeleteVideoCaptureAsync",
                Kind = "class",
                Call = function(Service: any): ...any
                    return Service:DeleteVideoCaptureAsync()
                end,
            },
        },
    },
    {
        Name = "saving a capture to the device is blocked",
        Level = "Strict",
        Danger = "copy a capture into the photo folder of the device",
        Calls = {
            {
                Service = "CaptureService",
                Method = "SaveVideoCaptureToExternalStorage",
                Kind = "class",
                Call = function(Service: any): ...any
                    return Service:SaveVideoCaptureToExternalStorage()
                end,
            },
            {
                Service = "CaptureService",
                Method = "SaveCaptureObjectToExternalStorage",
                Kind = "class",
                Call = function(Service: any): ...any
                    return Service:SaveCaptureObjectToExternalStorage()
                end,
            },
        },
    },
    {
        Name = "friend changes are blocked",
        Level = "Strict",
        Danger = "send a friend request or remove a friend in the name of the user",
        Calls = {
            {
                Service = "Player",
                Method = "RequestFriendship",
                Kind = "class",
                Call = function(Service: any): ...any
                    return Service:RequestFriendship()
                end,
            },
            {
                Service = "Player",
                Method = "RevokeFriendship",
                Kind = "class",
                Call = function(Service: any): ...any
                    return Service:RevokeFriendship()
                end,
            },
        },
    },
    {
        Name = "changing stored app data is blocked",
        Level = "Strict",
        Danger = "change data that the Roblox app stores on the PC",
        Calls = {
            {
                Service = "UserStorageService",
                Method = "SetItem",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:SetItem()
                end,
            },
            {
                Service = "AppStorageService",
                Method = "SetItem",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:SetItem()
                end,
            },
        },
    },
})

table.insert(Cases, {
    Name = "the player list still works",
    Level = "Strict",
    Expect = "Players:GetPlayers still returns the players, because almost each script needs it",
    Fix = 'Block the report methods of Players one by one. Do not refuse game:GetService("Players") or each method of the class',
    Run = function(Test: Types.Test)
        local List = Test:Runs("Players:GetPlayers", function(): any
            return game:GetService("Players"):GetPlayers()
        end)

        Test:Type(List, "table", "the player list")
        Test:True(
            table.find(List, game:GetService("Players").LocalPlayer) ~= nil,
            "the player list contains the local player"
        )
    end,
})

local Definition: Types.Definition = {
    Name = "Account changes are blocked",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Timeout = 15,
    Purpose = "Stops scripts from changing the avatar, sending chat, reporting players or signing in to another account",
    Signature = "32 Roblox methods that a script must not reach",
    Cases = Cases,
}

return Definition
