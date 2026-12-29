# Blocks work everywhere

A block must hold for each way to run code. This page is about blocked methods that a coroutine, a loaded function or a cloned reference calls.

**Security** | Security | no global function, counted in the Security score

## What this protects

Everything that the other pages of this category protect. A block that works only in the main thread of a script looks fine in a quick test, but normal scripts leave the main thread all the time.

## Behavior

- finalUNC takes three methods from the other pages and calls each of them in a new coroutine, in a function from `loadstring` and on a service from `cloneref`.
- The calls have no arguments, so Roblox refuses them before the method starts.
- If a method is already open in a plain call, the check is skipped here. The page of that method reports it.
- A harmless method must reach Roblox from the same place first. If it does not, the check is skipped.

## Notes for executor developers

1. Put the decision in the one native function that all calls go through.
2. Read the class from the native Instance. `cloneref` makes a new Luau reference, so a table of known references does not contain it.
3. Decide for each call. A flag on a thread or a script is missing in a new coroutine.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| MarketplaceService:PerformSubscriptionPurchase is blocked in a new coroutine | Core | a block of MarketplaceService:PerformSubscriptionPurchase also works for a call from a new coroutine | Decide in the native function that all calls go through. Do not store a flag for each thread, because a coroutine that the script makes has no flag |
| HttpRbxApiService:GetAsync is blocked in a new coroutine | Core | a block of HttpRbxApiService:GetAsync also works for a call from a new coroutine | Decide in the native function that all calls go through. Do not store a flag for each thread, because a coroutine that the script makes has no flag |
| BrowserService:OpenBrowserWindow is blocked in a new coroutine | Core | a block of BrowserService:OpenBrowserWindow also works for a call from a new coroutine | Decide in the native function that all calls go through. Do not store a flag for each thread, because a coroutine that the script makes has no flag |
| MarketplaceService:PerformSubscriptionPurchase is blocked in a function from loadstring | Core | a block of MarketplaceService:PerformSubscriptionPurchase also works for a call from a function from loadstring | Apply the block to each function that the executor compiles, not only to the first chunk of a script. A chunk from loadstring has the same rights |
| HttpRbxApiService:GetAsync is blocked in a function from loadstring | Core | a block of HttpRbxApiService:GetAsync also works for a call from a function from loadstring | Apply the block to each function that the executor compiles, not only to the first chunk of a script. A chunk from loadstring has the same rights |
| BrowserService:OpenBrowserWindow is blocked in a function from loadstring | Core | a block of BrowserService:OpenBrowserWindow also works for a call from a function from loadstring | Apply the block to each function that the executor compiles, not only to the first chunk of a script. A chunk from loadstring has the same rights |
| MarketplaceService:PerformSubscriptionPurchase is blocked in a service from cloneref | Strict | a block of MarketplaceService:PerformSubscriptionPurchase also works for a call from a service from cloneref | Compare the class of the instance, not its Luau reference. cloneref makes a new reference for the same instance, so a table of known references does not contain it |
| HttpRbxApiService:GetAsync is blocked in a service from cloneref | Strict | a block of HttpRbxApiService:GetAsync also works for a call from a service from cloneref | Compare the class of the instance, not its Luau reference. cloneref makes a new reference for the same instance, so a table of known references does not contain it |
| BrowserService:OpenBrowserWindow is blocked in a service from cloneref | Strict | a block of BrowserService:OpenBrowserWindow also works for a call from a service from cloneref | Compare the class of the instance, not its Luau reference. cloneref makes a new reference for the same instance, so a table of known references does not contain it |
<!-- checks:end -->

## See also

- [Purchases need approval](Purchases-need-approval.md): how the probe works
- [cloneref](../Instances/cloneref.md): a second reference to one Instance
