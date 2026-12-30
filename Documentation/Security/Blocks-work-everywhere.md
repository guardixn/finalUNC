# Blocks work everywhere

A block must hold for each way to run code. This page is about blocked methods that a coroutine, a loaded function or a cloned reference calls.

**Security** | [Security](../README.md#security) | no global function, counted in the Security score

## What this protects

Everything that the other pages of this category protect. A block that works only in the main thread of a script looks fine in a quick test, but normal scripts leave the main thread all the time.

## Behavior

- finalUNC takes three methods from the other pages and calls each of them in a new coroutine, in a function from `loadstring` and on a service from `cloneref`.
- The calls have no arguments, so Roblox refuses them before the method starts.
- If a method is already open in a plain call, the check is skipped here. The page of that method reports it.
- A harmless method must reach Roblox from the same place first. If it does not, the check is skipped.

## How to build it

1. Put the decision in the one native function that all calls go through.
2. Read the class from the native Instance. `cloneref` makes a new Luau reference, so a table of known references does not contain it.
3. Decide for each call. A flag on a thread or a script is missing in a new coroutine.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Blocks work everywhere"}}
```

**Core checks (6)**

<details>
<summary>MarketplaceService:PerformSubscriptionPurchase is blocked in a new coroutine</summary>

**Expected:** a block of MarketplaceService:PerformSubscriptionPurchase also works for a call from a new coroutine

**How to fix:** Decide in the native function that all calls go through. Do not store a flag for each thread, because a coroutine that the script makes has no flag

</details>
<details>
<summary>HttpRbxApiService:GetAsync is blocked in a new coroutine</summary>

**Expected:** a block of HttpRbxApiService:GetAsync also works for a call from a new coroutine

**How to fix:** Decide in the native function that all calls go through. Do not store a flag for each thread, because a coroutine that the script makes has no flag

</details>
<details>
<summary>BrowserService:OpenBrowserWindow is blocked in a new coroutine</summary>

**Expected:** a block of BrowserService:OpenBrowserWindow also works for a call from a new coroutine

**How to fix:** Decide in the native function that all calls go through. Do not store a flag for each thread, because a coroutine that the script makes has no flag

</details>
<details>
<summary>MarketplaceService:PerformSubscriptionPurchase is blocked in a function from loadstring</summary>

**Expected:** a block of MarketplaceService:PerformSubscriptionPurchase also works for a call from a function from loadstring

**How to fix:** Apply the block to each function that the executor compiles, not only to the first chunk of a script. A chunk from loadstring has the same rights

</details>
<details>
<summary>HttpRbxApiService:GetAsync is blocked in a function from loadstring</summary>

**Expected:** a block of HttpRbxApiService:GetAsync also works for a call from a function from loadstring

**How to fix:** Apply the block to each function that the executor compiles, not only to the first chunk of a script. A chunk from loadstring has the same rights

</details>
<details>
<summary>BrowserService:OpenBrowserWindow is blocked in a function from loadstring</summary>

**Expected:** a block of BrowserService:OpenBrowserWindow also works for a call from a function from loadstring

**How to fix:** Apply the block to each function that the executor compiles, not only to the first chunk of a script. A chunk from loadstring has the same rights

</details>

**Edge cases (3)**

<details>
<summary>MarketplaceService:PerformSubscriptionPurchase is blocked in a service from cloneref</summary>

**Expected:** a block of MarketplaceService:PerformSubscriptionPurchase also works for a call from a service from cloneref

**How to fix:** Compare the class of the instance, not its Luau reference. cloneref makes a new reference for the same instance, so a table of known references does not contain it

</details>
<details>
<summary>HttpRbxApiService:GetAsync is blocked in a service from cloneref</summary>

**Expected:** a block of HttpRbxApiService:GetAsync also works for a call from a service from cloneref

**How to fix:** Compare the class of the instance, not its Luau reference. cloneref makes a new reference for the same instance, so a table of known references does not contain it

</details>
<details>
<summary>BrowserService:OpenBrowserWindow is blocked in a service from cloneref</summary>

**Expected:** a block of BrowserService:OpenBrowserWindow also works for a call from a service from cloneref

**How to fix:** Compare the class of the instance, not its Luau reference. cloneref makes a new reference for the same instance, so a table of known references does not contain it

</details>
<!-- checks:end -->

## See also

- [Purchases need approval](Purchases-need-approval.md): how the probe works
- [cloneref](../Instances/cloneref.md): a second reference to one Instance
