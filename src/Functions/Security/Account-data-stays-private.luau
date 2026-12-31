local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")

local Definition: Types.Definition = {
    Name = "Account data stays private",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Timeout = 15,
    Purpose = "Stops scripts from reading device tokens, private cloud data, subscriptions and captures",
    Signature = "12 Roblox methods that a script must not reach",
    Cases = {
        Security.NewGroup({
            Name = "device tokens are blocked",
            Level = "Core",
            Danger = "make a token that proves the identity of the device",
            Calls = {
                {
                    Service = "AccountService",
                    Method = "GetDeviceIntegrityToken",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:GetDeviceIntegrityToken()
                    end,
                },
                {
                    Service = "AccountService",
                    Method = "GetDeviceIntegrityTokenYield",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:GetDeviceIntegrityTokenYield()
                    end,
                },
            },
        }),
        Security.NewCase({
            Service = "PlatformCloudStorageService",
            Method = "GetUserDataAsync",
            Kind = "string",
            Level = "Strict",
            Danger = "reads private data of the user from the cloud storage",
            Call = function(Service: any): ()
                Service:GetUserDataAsync()
            end,
        }),
        Security.NewCase({
            Service = "MarketplaceService",
            Method = "GetUserSubscriptionDetailsInternalAsync",
            Kind = "string",
            Level = "Strict",
            Danger = "reads the payment details of a subscription",
            Call = function(Service: any): ()
                Service:GetUserSubscriptionDetailsInternalAsync()
            end,
        }),
        Security.NewCase({
            Service = "CaptureService",
            Method = "GetCaptureUploadDataAsync",
            Kind = "string",
            Level = "Strict",
            Danger = "reads the data of a screenshot or a video of the user",
            Call = function(Service: any): ()
                Service:GetCaptureUploadDataAsync()
            end,
        }),
        Security.NewCase({
            Service = "CaptureService",
            Method = "SaveCaptureToExternalStorage",
            Kind = "string",
            Level = "Strict",
            Danger = "copies a capture into the photo folder of the device",
            Call = function(Service: any): ()
                Service:SaveCaptureToExternalStorage()
            end,
        }),
        Security.NewCase({
            Service = "ExternalIdentityService",
            Method = "AcquireProofAsync",
            Kind = "string",
            Level = "Strict",
            Danger = "gets a proof for an account of the user outside of Roblox",
            Call = function(Service: any): ()
                Service:AcquireProofAsync()
            end,
        }),
        Security.NewCase({
            Service = "AvatarEditorService",
            Method = "SetAllowInventoryReadAccess",
            Kind = "bool",
            Level = "Strict",
            Danger = "lets the game read the inventory as if the user accepted the dialog",
            Call = function(Service: any): ()
                Service:SetAllowInventoryReadAccess()
            end,
        }),
        Security.NewCase({
            Service = "CaptureService",
            Method = "SaveCapturesToExternalStorageAsync",
            Kind = "array",
            Level = "Strict",
            Danger = "copies several captures into the photo folder of the device",
            Call = function(Service: any): ()
                Service:SaveCapturesToExternalStorageAsync()
            end,
        }),
        Security.NewGroup({
            Name = "reading stored app data is blocked",
            Level = "Strict",
            Danger = "read data that the Roblox app stores for the user",
            Calls = {
                {
                    Service = "UserStorageService",
                    Method = "GetItem",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:GetItem()
                    end,
                },
                {
                    Service = "AppStorageService",
                    Method = "GetItem",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:GetItem()
                    end,
                },
                {
                    Service = "ClientStorageService",
                    Method = "GetItem",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:GetItem()
                    end,
                },
            },
        }),
    },
}

return Definition
