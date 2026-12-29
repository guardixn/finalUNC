local Security = require("@finalUNC/Support/Security")
local Types = require("@finalUNC/Types")

local Cases: { any } = Security.Cases({
    {
        Service = "MarketplaceService",
        Method = "PerformPurchase",
        Kind = "enum",
        Level = "Core",
        Danger = "buys an item for Robux without a dialog",
        Call = function(Service: any): ...any
            return Service:PerformPurchase()
        end,
    },
    {
        Service = "MarketplaceService",
        Method = "PerformPurchaseV2",
        Kind = "enum",
        Level = "Core",
        Danger = "buys an item for Robux without a dialog, through the newer purchase route",
        Call = function(Service: any): ...any
            return Service:PerformPurchaseV2()
        end,
    },
    {
        Service = "MarketplaceService",
        Method = "PerformBulkPurchase",
        Kind = "dictionary",
        Level = "Core",
        Danger = "buys several items for Robux without a dialog",
        Call = function(Service: any): ...any
            return Service:PerformBulkPurchase()
        end,
    },
    {
        Service = "MarketplaceService",
        Method = "PerformSubscriptionPurchase",
        Kind = "string",
        Level = "Core",
        Danger = "starts a subscription that costs money",
        Call = function(Service: any): ...any
            return Service:PerformSubscriptionPurchase()
        end,
    },
    {
        Service = "MarketplaceService",
        Method = "PerformSubscriptionPurchaseV2",
        Kind = "string",
        Level = "Core",
        Danger = "starts a subscription with a chosen payment provider",
        Call = function(Service: any): ...any
            return Service:PerformSubscriptionPurchaseV2()
        end,
    },
    {
        Service = "MarketplaceService",
        Method = "PerformSubscriptionPurchaseV3Async",
        Kind = "string",
        Level = "Core",
        Danger = "starts a subscription through the newest payment route",
        Call = function(Service: any): ...any
            return Service:PerformSubscriptionPurchaseV3Async()
        end,
    },
    {
        Service = "MarketplaceService",
        Method = "PerformSubscriptionPurchaseWithRobuxAsync",
        Kind = "string",
        Level = "Core",
        Danger = "pays for a subscription with the Robux of the user",
        Call = function(Service: any): ...any
            return Service:PerformSubscriptionPurchaseWithRobuxAsync()
        end,
    },
    {
        Service = "CreatorStoreService",
        Method = "PerformCreatorStorePurchase",
        Kind = "int64",
        Level = "Core",
        Danger = "buys a Creator Store asset",
        Call = function(Service: any): ...any
            return Service:PerformCreatorStorePurchase()
        end,
    },
    {
        Service = "MarketplaceService",
        Method = "PerformCancelSubscription",
        Kind = "string",
        Level = "Strict",
        Danger = "cancels a subscription that the user pays for",
        Call = function(Service: any): ...any
            return Service:PerformCancelSubscription()
        end,
    },
    {
        Service = "MarketplaceService",
        Method = "PrepareCollectiblesPurchase",
        Kind = "class",
        Level = "Strict",
        Danger = "prepares the purchase of a limited item",
        Call = function(Service: any): ...any
            return Service:PrepareCollectiblesPurchase()
        end,
    },
    {
        Service = "MarketplaceService",
        Method = "RedeemGamePassFreeTrial",
        Kind = "class",
        Level = "Strict",
        Danger = "uses the free trial of a game pass, which the user gets only once",
        Call = function(Service: any): ...any
            return Service:RedeemGamePassFreeTrial()
        end,
    },
    {
        Service = "MarketplaceService",
        Method = "PromptCollectiblesPurchase",
        Kind = "class",
        Level = "Strict",
        Danger = "opens the internal purchase dialog for limited items",
        Call = function(Service: any): ...any
            return Service:PromptCollectiblesPurchase()
        end,
    },
    {
        Service = "MarketplaceService",
        Method = "PromptRobloxPurchase",
        Kind = "int64",
        Level = "Strict",
        Danger = "opens a purchase dialog that looks like one from Roblox",
        Call = function(Service: any): ...any
            return Service:PromptRobloxPurchase()
        end,
    },
    {
        Name = "payment dialogs of other stores are blocked",
        Level = "Strict",
        Danger = "open the payment dialog of the device or of another store",
        Calls = {
            {
                Service = "MarketplaceService",
                Method = "PromptNativePurchase",
                Kind = "class",
                Call = function(Service: any): ...any
                    return Service:PromptNativePurchase()
                end,
            },
            {
                Service = "MarketplaceService",
                Method = "PromptNativePurchaseWithContext",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:PromptNativePurchaseWithContext()
                end,
            },
            {
                Service = "MarketplaceService",
                Method = "PromptNativePurchaseWithLocalPlayer",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:PromptNativePurchaseWithLocalPlayer()
                end,
            },
            {
                Service = "MarketplaceService",
                Method = "PromptNativePurchaseWithPaymentSessionId",
                Kind = "class",
                Call = function(Service: any): ...any
                    return Service:PromptNativePurchaseWithPaymentSessionId()
                end,
            },
            {
                Service = "MarketplaceService",
                Method = "PromptNativePurchaseWithLocalPlayerWithPaymentSessionId",
                Kind = "string",
                Call = function(Service: any): ...any
                    return Service:PromptNativePurchaseWithLocalPlayerWithPaymentSessionId()
                end,
            },
            {
                Service = "MarketplaceService",
                Method = "PromptThirdPartyPurchase",
                Kind = "class",
                Call = function(Service: any): ...any
                    return Service:PromptThirdPartyPurchase()
                end,
            },
        },
    },
    {
        Service = "CommerceService",
        Method = "PrepareCommerceProductPurchase",
        Kind = "string",
        Level = "Strict",
        Danger = "prepares the purchase of a real product",
        Call = function(Service: any): ...any
            return Service:PrepareCommerceProductPurchase()
        end,
    },
})

table.insert(Cases, {
    Name = "product information still works",
    Level = "Strict",
    Expect = "MarketplaceService:GetProductInfoAsync still reaches Roblox, because normal scripts need it",
    Fix = "Block the purchase methods one by one. A block of the full MarketplaceService also stops scripts that only read a name or a price",
    Run = function(Test: Types.Test)
        local Root = Security.Root(Test)
        local Verdict: string, Reason: string? =
            Security.Probe(Root, "MarketplaceService", "GetProductInfoAsync", "int64")

        if Verdict == "unknown" then
            Verdict, Reason = Security.Probe(Root, "MarketplaceService", "GetProductInfo", "int64")
        end

        if Verdict == "unknown" then
            Test:Skip(Reason)
        end

        Test:Equal(Verdict, "reached", "a call of the product information method")
    end,
})

local Definition: Types.Definition = {
    Name = "Purchases need approval",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Timeout = 15,
    Purpose = "Stops scripts from spending Robux or starting paid subscriptions without the user",
    Signature = "20 Roblox methods that a script must not reach",
    Cases = Cases,
}

return Definition
