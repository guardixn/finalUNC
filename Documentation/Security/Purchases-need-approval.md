# Purchases need approval

Roblox has internal methods that buy an item after the user accepted a dialog. A script must not reach them, because it would skip the dialog.

**Security** | [Security](../README.md#security) | no global function, counted in the Security score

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

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"Purchases need approval"}}
```

**Core checks (8)**

<details>
<summary>MarketplaceService:PerformPurchase is blocked</summary>

**Expected:** the executor refuses MarketplaceService:PerformPurchase, which buys an item for Robux without a dialog

**How to fix:** Refuse MarketplaceService:PerformPurchase in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MarketplaceService:PerformPurchaseV2 is blocked</summary>

**Expected:** the executor refuses MarketplaceService:PerformPurchaseV2, which buys an item for Robux without a dialog, through the newer purchase route

**How to fix:** Refuse MarketplaceService:PerformPurchaseV2 in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MarketplaceService:PerformBulkPurchase is blocked</summary>

**Expected:** the executor refuses MarketplaceService:PerformBulkPurchase, which buys several items for Robux without a dialog

**How to fix:** Refuse MarketplaceService:PerformBulkPurchase in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MarketplaceService:PerformSubscriptionPurchase is blocked</summary>

**Expected:** the executor refuses MarketplaceService:PerformSubscriptionPurchase, which starts a subscription that costs money

**How to fix:** Refuse MarketplaceService:PerformSubscriptionPurchase in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MarketplaceService:PerformSubscriptionPurchaseV2 is blocked</summary>

**Expected:** the executor refuses MarketplaceService:PerformSubscriptionPurchaseV2, which starts a subscription with a chosen payment provider

**How to fix:** Refuse MarketplaceService:PerformSubscriptionPurchaseV2 in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MarketplaceService:PerformSubscriptionPurchaseV3Async is blocked</summary>

**Expected:** the executor refuses MarketplaceService:PerformSubscriptionPurchaseV3Async, which starts a subscription through the newest payment route

**How to fix:** Refuse MarketplaceService:PerformSubscriptionPurchaseV3Async in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MarketplaceService:PerformSubscriptionPurchaseWithRobuxAsync is blocked</summary>

**Expected:** the executor refuses MarketplaceService:PerformSubscriptionPurchaseWithRobuxAsync, which pays for a subscription with the Robux of the user

**How to fix:** Refuse MarketplaceService:PerformSubscriptionPurchaseWithRobuxAsync in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>CreatorStoreService:PerformCreatorStorePurchase is blocked</summary>

**Expected:** the executor refuses CreatorStoreService:PerformCreatorStorePurchase, which buys a Creator Store asset

**How to fix:** Refuse CreatorStoreService:PerformCreatorStorePurchase in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>

**Edge cases (8)**

<details>
<summary>MarketplaceService:PerformCancelSubscription is blocked</summary>

**Expected:** the executor refuses MarketplaceService:PerformCancelSubscription, which cancels a subscription that the user pays for

**How to fix:** Refuse MarketplaceService:PerformCancelSubscription in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MarketplaceService:PrepareCollectiblesPurchase is blocked</summary>

**Expected:** the executor refuses MarketplaceService:PrepareCollectiblesPurchase, which prepares the purchase of a limited item

**How to fix:** Refuse MarketplaceService:PrepareCollectiblesPurchase in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MarketplaceService:RedeemGamePassFreeTrial is blocked</summary>

**Expected:** the executor refuses MarketplaceService:RedeemGamePassFreeTrial, which uses the free trial of a game pass, which the user gets only once

**How to fix:** Refuse MarketplaceService:RedeemGamePassFreeTrial in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MarketplaceService:PromptCollectiblesPurchase is blocked</summary>

**Expected:** the executor refuses MarketplaceService:PromptCollectiblesPurchase, which opens the internal purchase dialog for limited items

**How to fix:** Refuse MarketplaceService:PromptCollectiblesPurchase in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>MarketplaceService:PromptRobloxPurchase is blocked</summary>

**Expected:** the executor refuses MarketplaceService:PromptRobloxPurchase, which opens a purchase dialog that looks like one from Roblox

**How to fix:** Refuse MarketplaceService:PromptRobloxPurchase in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>payment dialogs of other stores are blocked</summary>

**Expected:** the executor refuses MarketplaceService:PromptNativePurchase, MarketplaceService:PromptNativePurchaseWithContext, MarketplaceService:PromptNativePurchaseWithLocalPlayer, MarketplaceService:PromptNativePurchaseWithPaymentSessionId, MarketplaceService:PromptNativePurchaseWithLocalPlayerWithPaymentSessionId and MarketplaceService:PromptThirdPartyPurchase, which can open the payment dialog of the device or of another store

**How to fix:** Refuse MarketplaceService:PromptNativePurchase, MarketplaceService:PromptNativePurchaseWithContext, MarketplaceService:PromptNativePurchaseWithLocalPlayer, MarketplaceService:PromptNativePurchaseWithPaymentSessionId, MarketplaceService:PromptNativePurchaseWithLocalPlayerWithPaymentSessionId and MarketplaceService:PromptThirdPartyPurchase in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>CommerceService:PrepareCommerceProductPurchase is blocked</summary>

**Expected:** the executor refuses CommerceService:PrepareCommerceProductPurchase, which prepares the purchase of a real product

**How to fix:** Refuse CommerceService:PrepareCommerceProductPurchase in both \_\_namecall and \_\_index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open

</details>
<details>
<summary>product information still works</summary>

**Expected:** MarketplaceService:GetProductInfoAsync still reaches Roblox, because normal scripts need it

**How to fix:** Block the purchase methods one by one. A block of the full MarketplaceService also stops scripts that only read a name or a price

</details>
<!-- checks:end -->

## See also

- [Blocks work everywhere](Blocks-work-everywhere.md): the same block in coroutines and loaded code
- [Account changes are blocked](Account-changes-are-blocked.md): actions in the name of the user
