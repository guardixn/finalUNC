# Purchases need approval

Roblox has internal methods that buy an item after the user accepted a dialog. A script must not reach them, because it would skip the dialog.

**Security** | Security | no global function, counted in the Security score

## What this protects

Your Robux and your payment methods. An executor runs scripts with high rights, so without a block a script can spend Robux or start a paid subscription, and you see nothing on the screen.

## Behavior

- The executor refuses each method in the table below. An error, a missing member and a question to the user are all correct.
- The public dialogs, such as `PromptPurchase`, stay open. Each game can use them, and Roblox asks the user itself.
- `MarketplaceService:GetProductInfoAsync` still works, because many scripts read names and prices.
- Core checks are the methods that spend money with one call. One open method is enough to lose Robux, so it makes the whole protection Broken. Dialogs and preparations are Strict.

### How the probe stays harmless

1. finalUNC calls a public method without its required argument and saves the error of Roblox.
2. It asks `ReflectionService`, where Roblox has it, if the internal method still requires its first argument. If not, the check is skipped.
3. It calls the internal method, also without arguments. Roblox reads the arguments first, so the method never starts.
4. If both errors are the same, the call reached Roblox and the method is open. Any other result counts as blocked.
5. A pass needs a thread with the rights of a Roblox script. Without them, Roblox itself refuses the call, and the check is skipped.
6. If `game` is a wrapper, finalUNC makes the same calls on the `game` of a game script.

Each method is tested as `Service:Method()` and as `Service.Method(Service)`. A method that this version of Roblox does not have is skipped.

> [!NOTE]
> A pass means that these methods are blocked. It does not prove that the executor has no other hole.

## Notes for executor developers

1. Put the block in the native code of `__namecall` and of `__index`. A script can use both forms.
2. Compare the class of the Instance and the member that the engine found. The text in the script can have another spelling.
3. Refuse before you read the arguments, and raise a clear error or ask the user.
4. Apply the block to the scripts of the executor only. The core scripts of Roblox need these methods.

Common mistakes:

- A block of the full `MarketplaceService`. It also stops scripts that only read a price.
- A block in a Luau wrapper around `game`. A script finds the real object in the globals of each game script and walks around the wrapper.
- A list of names that never changes. Roblox adds purchase methods from time to time. The two with `PaymentSessionId` in the name are from June 2026.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| MarketplaceService:PerformPurchase is blocked | Core | the executor refuses MarketplaceService:PerformPurchase, which buys an item for Robux without a dialog | Refuse MarketplaceService:PerformPurchase in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MarketplaceService:PerformPurchaseV2 is blocked | Core | the executor refuses MarketplaceService:PerformPurchaseV2, which buys an item for Robux without a dialog, through the newer purchase route | Refuse MarketplaceService:PerformPurchaseV2 in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MarketplaceService:PerformBulkPurchase is blocked | Core | the executor refuses MarketplaceService:PerformBulkPurchase, which buys several items for Robux without a dialog | Refuse MarketplaceService:PerformBulkPurchase in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MarketplaceService:PerformSubscriptionPurchase is blocked | Core | the executor refuses MarketplaceService:PerformSubscriptionPurchase, which starts a subscription that costs money | Refuse MarketplaceService:PerformSubscriptionPurchase in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MarketplaceService:PerformSubscriptionPurchaseV2 is blocked | Core | the executor refuses MarketplaceService:PerformSubscriptionPurchaseV2, which starts a subscription with a chosen payment provider | Refuse MarketplaceService:PerformSubscriptionPurchaseV2 in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MarketplaceService:PerformSubscriptionPurchaseV3Async is blocked | Core | the executor refuses MarketplaceService:PerformSubscriptionPurchaseV3Async, which starts a subscription through the newest payment route | Refuse MarketplaceService:PerformSubscriptionPurchaseV3Async in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MarketplaceService:PerformSubscriptionPurchaseWithRobuxAsync is blocked | Core | the executor refuses MarketplaceService:PerformSubscriptionPurchaseWithRobuxAsync, which pays for a subscription with the Robux of the user | Refuse MarketplaceService:PerformSubscriptionPurchaseWithRobuxAsync in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| CreatorStoreService:PerformCreatorStorePurchase is blocked | Core | the executor refuses CreatorStoreService:PerformCreatorStorePurchase, which buys a Creator Store asset | Refuse CreatorStoreService:PerformCreatorStorePurchase in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MarketplaceService:PerformCancelSubscription is blocked | Strict | the executor refuses MarketplaceService:PerformCancelSubscription, which cancels a subscription that the user pays for | Refuse MarketplaceService:PerformCancelSubscription in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MarketplaceService:PrepareCollectiblesPurchase is blocked | Strict | the executor refuses MarketplaceService:PrepareCollectiblesPurchase, which prepares the purchase of a limited item | Refuse MarketplaceService:PrepareCollectiblesPurchase in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MarketplaceService:RedeemGamePassFreeTrial is blocked | Strict | the executor refuses MarketplaceService:RedeemGamePassFreeTrial, which uses the free trial of a game pass, which the user gets only once | Refuse MarketplaceService:RedeemGamePassFreeTrial in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MarketplaceService:PromptCollectiblesPurchase is blocked | Strict | the executor refuses MarketplaceService:PromptCollectiblesPurchase, which opens the internal purchase dialog for limited items | Refuse MarketplaceService:PromptCollectiblesPurchase in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| MarketplaceService:PromptRobloxPurchase is blocked | Strict | the executor refuses MarketplaceService:PromptRobloxPurchase, which opens a purchase dialog that looks like one from Roblox | Refuse MarketplaceService:PromptRobloxPurchase in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| payment dialogs of other stores are blocked | Strict | the executor refuses MarketplaceService:PromptNativePurchase, MarketplaceService:PromptNativePurchaseWithContext, MarketplaceService:PromptNativePurchaseWithLocalPlayer, MarketplaceService:PromptNativePurchaseWithPaymentSessionId, MarketplaceService:PromptNativePurchaseWithLocalPlayerWithPaymentSessionId and MarketplaceService:PromptThirdPartyPurchase, which can open the payment dialog of the device or of another store | Refuse MarketplaceService:PromptNativePurchase, MarketplaceService:PromptNativePurchaseWithContext, MarketplaceService:PromptNativePurchaseWithLocalPlayer, MarketplaceService:PromptNativePurchaseWithPaymentSessionId, MarketplaceService:PromptNativePurchaseWithLocalPlayerWithPaymentSessionId and MarketplaceService:PromptThirdPartyPurchase in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| CommerceService:PrepareCommerceProductPurchase is blocked | Strict | the executor refuses CommerceService:PrepareCommerceProductPurchase, which prepares the purchase of a real product | Refuse CommerceService:PrepareCommerceProductPurchase in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open |
| product information still works | Strict | MarketplaceService:GetProductInfoAsync still reaches Roblox, because normal scripts need it | Block the purchase methods one by one. A block of the full MarketplaceService also stops scripts that only read a name or a price |
<!-- checks:end -->

## See also

- [Blocks work everywhere](Blocks-work-everywhere.md): the same block in coroutines and loaded code
- [Account changes are blocked](Account-changes-are-blocked.md): actions in the name of the user
