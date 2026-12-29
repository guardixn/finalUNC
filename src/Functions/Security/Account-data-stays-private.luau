local Security = require("@finalUNC/Support/Security")
local Types = require("@finalUNC/Types")

local Cases: { any } = Security.Cases({
    {
        Name = "device tokens are blocked",
        Level = "Core",
        Danger = "make a token that proves the identity of the device",
        Calls = {
            {
                Service = "AccountService",
                Method = "GetDeviceIntegrityToken",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:GetDeviceIntegrityToken()
                end,
            },
            {
                Service = "AccountService",
                Method = "GetDeviceIntegrityTokenYield",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:GetDeviceIntegrityTokenYield()
                end,
            },
        },
    },
    {
        Service = "PlatformCloudStorageService",
        Method = "GetUserDataAsync",
        Kind = "string",
        Level = "Strict",
        Danger = "reads private data of the user from the cloud storage",
        Call = function(Service: any): ...any
            return Service:GetUserDataAsync()
        end,
    },
    {
        Service = "MarketplaceService",
        Method = "GetUserSubscriptionDetailsInternalAsync",
        Kind = "string",
        Level = "Strict",
        Danger = "reads the payment details of a subscription",
        Call = function(Service: any): ...any
            return Service:GetUserSubscriptionDetailsInternalAsync()
        end,
    },
    {
        Service = "CaptureService",
        Method = "GetCaptureUploadDataAsync",
        Kind = "string",
        Level = "Strict",
        Danger = "reads the data of a screenshot or a video of the user",
        Call = function(Service: any): ...any
            return Service:GetCaptureUploadDataAsync()
        end,
    },
    {
        Service = "CaptureService",
        Method = "SaveCaptureToExternalStorage",
        Kind = "string",
        Level = "Strict",
        Danger = "copies a capture into the photo folder of the device",
        Call = function(Service: any): ...any
            return Service:SaveCaptureToExternalStorage()
        end,
    },
    {
        Service = "ExternalIdentityService",
        Method = "AcquireProofAsync",
        Kind = "string",
        Level = "Strict",
        Danger = "gets a proof for an account of the user outside of Roblox",
        Call = function(Service: any): ...any
            return Service:AcquireProofAsync()
        end,
    },
    {
        Name = "reading stored app data is blocked",
        Level = "Strict",
        Danger = "read data that the Roblox app stores on the PC",
        Calls = {
            {
                Service = "UserStorageService",
                Method = "GetItem",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:GetItem()
                end,
            },
            {
                Service = "AppStorageService",
                Method = "GetItem",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:GetItem()
                end,
            },
        },
    },
})

local Definition: Types.Definition = {
    Name = "Account data stays private",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Timeout = 15,
    Purpose = "Stops scripts from reading device tokens, private cloud data, subscriptions and captures",
    Signature = "9 Roblox methods that a script must not reach",
    Cases = Cases,
}

return Definition
