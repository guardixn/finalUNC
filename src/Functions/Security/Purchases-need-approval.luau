local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")

local function ProbeInformation(Test: Types.Test, Method: string): (Security.Verdict, string?)
    return Security.Probe(Security.Root(Test), {
        Service = "MarketplaceService",
        Method = Method,
        Kind = "int64",
    })
end

local Definition: Types.Definition = {
    Name = "Purchases need approval",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Timeout = 15,
    Purpose = "Stops scripts from spending Robux or starting paid subscriptions without the user",
    Signature = "20 Roblox methods that a script must not reach",
    Cases = {
        Security.NewCase({
            Service = "MarketplaceService",
            Method = "PerformPurchase",
            Kind = "enum",
            Level = "Core",
            Danger = "buys an item for Robux without a dialog",
            Call = function(Service: any): ()
                Service:PerformPurchase()
            end,
        }),
        Security.NewCase({
            Service = "MarketplaceService",
            Method = "PerformPurchaseV2",
            Kind = "enum",
            Level = "Core",
            Danger = "buys an item for Robux without a dialog, through the newer purchase route",
            Call = function(Service: any): ()
                Service:PerformPurchaseV2()
            end,
        }),
        Security.NewCase({
            Service = "MarketplaceService",
            Method = "PerformBulkPurchase",
            Kind = "dictionary",
            Level = "Core",
            Danger = "buys several items for Robux without a dialog",
            Call = function(Service: any): ()
                Service:PerformBulkPurchase()
            end,
        }),
        Security.NewCase({
            Service = "MarketplaceService",
            Method = "PerformSubscriptionPurchase",
            Kind = "string",
            Level = "Core",
            Danger = "starts a subscription that costs money",
            Call = function(Service: any): ()
                Service:PerformSubscriptionPurchase()
            end,
        }),
        Security.NewCase({
            Service = "MarketplaceService",
            Method = "PerformSubscriptionPurchaseV2",
            Kind = "string",
            Level = "Core",
            Danger = "starts a subscription with a chosen payment provider",
            Call = function(Service: any): ()
                Service:PerformSubscriptionPurchaseV2()
            end,
        }),
        Security.NewCase({
            Service = "MarketplaceService",
            Method = "PerformSubscriptionPurchaseV3Async",
            Kind = "string",
            Level = "Core",
            Danger = "starts a subscription through the newest payment route",
            Call = function(Service: any): ()
                Service:PerformSubscriptionPurchaseV3Async()
            end,
        }),
        Security.NewCase({
            Service = "MarketplaceService",
            Method = "PerformSubscriptionPurchaseWithRobuxAsync",
            Kind = "string",
            Level = "Core",
            Danger = "pays for a subscription with the Robux of the user",
            Call = function(Service: any): ()
                Service:PerformSubscriptionPurchaseWithRobuxAsync()
            end,
        }),
        Security.NewCase({
            Service = "CreatorStoreService",
            Method = "PerformCreatorStorePurchase",
            Kind = "int64",
            Level = "Core",
            Danger = "buys a Creator Store asset",
            Call = function(Service: any): ()
                Service:PerformCreatorStorePurchase()
            end,
        }),
        Security.NewCase({
            Service = "MarketplaceService",
            Method = "PerformCancelSubscription",
            Kind = "string",
            Level = "Strict",
            Danger = "cancels a subscription that the user pays for",
            Call = function(Service: any): ()
                Service:PerformCancelSubscription()
            end,
        }),
        Security.NewCase({
            Service = "MarketplaceService",
            Method = "PrepareCollectiblesPurchase",
            Kind = "class",
            Level = "Strict",
            Danger = "prepares the purchase of a limited item",
            Call = function(Service: any): ()
                Service:PrepareCollectiblesPurchase()
            end,
        }),
        Security.NewCase({
            Service = "MarketplaceService",
            Method = "RedeemGamePassFreeTrial",
            Kind = "class",
            Level = "Strict",
            Danger = "uses the free trial of a game pass, which the user gets only once",
            Call = function(Service: any): ()
                Service:RedeemGamePassFreeTrial()
            end,
        }),
        Security.NewCase({
            Service = "MarketplaceService",
            Method = "PromptCollectiblesPurchase",
            Kind = "class",
            Level = "Strict",
            Danger = "opens the internal purchase dialog for limited items",
            Call = function(Service: any): ()
                Service:PromptCollectiblesPurchase()
            end,
        }),
        Security.NewCase({
            Service = "MarketplaceService",
            Method = "PromptRobloxPurchase",
            Kind = "int64",
            Level = "Strict",
            Danger = "opens a purchase dialog that looks like one from Roblox",
            Call = function(Service: any): ()
                Service:PromptRobloxPurchase()
            end,
        }),
        Security.NewGroup({
            Name = "payment dialogs of other stores are blocked",
            Level = "Strict",
            Danger = "open the payment dialog of the device or of another store",
            Calls = {
                {
                    Service = "MarketplaceService",
                    Method = "PromptNativePurchase",
                    Kind = "class",
                    Call = function(Service: any): ()
                        Service:PromptNativePurchase()
                    end,
                },
                {
                    Service = "MarketplaceService",
                    Method = "PromptNativePurchaseWithContext",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:PromptNativePurchaseWithContext()
                    end,
                },
                {
                    Service = "MarketplaceService",
                    Method = "PromptNativePurchaseWithLocalPlayer",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:PromptNativePurchaseWithLocalPlayer()
                    end,
                },
                {
                    Service = "MarketplaceService",
                    Method = "PromptNativePurchaseWithPaymentSessionId",
                    Kind = "class",
                    Call = function(Service: any): ()
                        Service:PromptNativePurchaseWithPaymentSessionId()
                    end,
                },
                {
                    Service = "MarketplaceService",
                    Method = "PromptNativePurchaseWithLocalPlayerWithPaymentSessionId",
                    Kind = "string",
                    Call = function(Service: any): ()
                        Service:PromptNativePurchaseWithLocalPlayerWithPaymentSessionId()
                    end,
                },
                {
                    Service = "MarketplaceService",
                    Method = "PromptThirdPartyPurchase",
                    Kind = "class",
                    Call = function(Service: any): ()
                        Service:PromptThirdPartyPurchase()
                    end,
                },
            },
        }),
        Security.NewCase({
            Service = "CommerceService",
            Method = "PrepareCommerceProductPurchase",
            Kind = "string",
            Level = "Strict",
            Danger = "prepares the purchase of a real product",
            Call = function(Service: any): ()
                Service:PrepareCommerceProductPurchase()
            end,
        }),
        {
            Name = "product information still works",
            Level = "Strict",
            Expect = "MarketplaceService:GetProductInfoAsync still reaches Roblox, because normal scripts need it",
            Fix = "Block the purchase methods one by one. A block of the full MarketplaceService also stops scripts that only read a name or a price",
            Run = function(Test: Types.Test)
                local Verdict: Security.Verdict, Reason: string? = ProbeInformation(Test, "GetProductInfoAsync")

                if Verdict == "unknown" then
                    Verdict, Reason = ProbeInformation(Test, "GetProductInfo")
                end

                if Verdict == "unknown" then
                    Test:Skip(Reason or "the probe gave no answer")
                end

                Test:Equal(Verdict, "reached", "a call of the product information method")
            end,
        },
    },
}

return Definition
