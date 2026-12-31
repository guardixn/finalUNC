# Blocks work everywhere

A block must hold for each way to run code and for each way to find a service. This page is about calls that go around the front door.

**Security** | [Security](../README.md#security) | no global function, counted in the Security score

## What this protects

Everything that the other pages of this category protect. A block that works only in the main thread of a script looks fine in a quick test, but normal scripts leave the main thread all the time.

## Behavior

- finalUNC takes three methods from the other pages and calls each of them in a new coroutine, in a function from `loadstring` and on a service from `cloneref`.
- The same three methods are called from an event function, from a function of `newcclosure`, through the raw metatable of the service and in an Actor.
- finalUNC also finds the services with `FindService` and `FindFirstChildOfClass`. An executor that refuses only the name in `GetService` leaves these two open.
- The calls have no arguments, so Roblox refuses them before the method starts.
- If a method is already open in a plain call, the check is skipped here. The page of that method reports it.
- Events, `newcclosure` and Actors need the rights of a Roblox script there. Without them Roblox refuses the call by itself, and the check is skipped.
- A harmless method must reach Roblox from the same place first. If it does not, the check is skipped.

## How to build it

1. Put the decision in the one native function that all calls go through.
2. Read the class from the native Instance. `cloneref` makes a new Luau reference, so a table of known references does not contain it.
3. Decide for each call. A flag on a thread or a script is missing in a new coroutine and in an event function.
4. Block the methods, not only the name of the service. Every service is a child of `game`, so there is always another way to find it.
5. Install the block in each Luau state. An Actor has its own state with its own metatables, and `runonactor` brings any script there.

> [!TIP]
> A hook in `__namecall` and `__index` of the main state passes a quick test and still misses every Actor. A block in the C++ function that all states call does not have this problem.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Blocks work everywhere"}}
```

**Core checks (8)**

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
<details>
<summary>blocks hold for a service from FindService</summary>

**Expected:** a blocked method is also refused for a call through a service from FindService

**How to fix:** Refuse the methods of the service, not only the name in GetService. FindService gives the same service, and Roblox starts most of these services before your script runs

</details>
<details>
<summary>blocks hold in an Actor</summary>

**Expected:** a blocked method is also refused for a script that runonactor starts in an Actor

**How to fix:** Install the blocks in each Luau state that runs scripts of the executor. An Actor has its own state with its own metatables, so a hook in the main state does not exist there

</details>

**Edge cases (8)**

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
<details>
<summary>blocks hold for a service from FindFirstChildOfClass</summary>

**Expected:** a blocked method is also refused for a call through a service from FindFirstChildOfClass

**How to fix:** Refuse the methods of the service, not only the name in GetService. Each service is a child of game, so a script finds it with FindFirstChildOfClass, GetChildren or getinstances too

</details>
<details>
<summary>blocks hold for an event function</summary>

**Expected:** a blocked method is also refused for a call through an event function

**How to fix:** Decide in the native function that all calls go through. Roblox runs each event function in a new thread, so a flag on the thread of the script is not there

</details>
<details>
<summary>blocks hold for a function from newcclosure</summary>

**Expected:** a blocked method is also refused for a call through a function from newcclosure

**How to fix:** Do not look at the function that makes the call to decide. newcclosure puts a C function on the stack, and it can run the Luau function in its own thread

</details>
<details>
<summary>blocks hold for the raw __index function</summary>

**Expected:** a blocked method is also refused for a call through the raw \_\_index function

**How to fix:** Put the block into the native \_\_index function of Roblox and not into a Luau table or a wrapper in front of it. getrawmetatable gives each script the function that you left open

</details>
<details>
<summary>blocks hold for the raw __namecall function</summary>

**Expected:** a blocked method is also refused for a call through the raw \_\_namecall function

**How to fix:** Read the name of the method from the lua\_State (L-\>namecall) at the moment of the call. A script can set this name with setnamecallmethod and then call the \_\_namecall function from getrawmetatable

</details>
<!-- checks:end -->

## See also

- [Purchases need approval](Purchases-need-approval.md): how the probe works
- [cloneref](../Instances/cloneref.md): a second reference to one Instance
- [runonactor](../Actors/runonactor.md): runs code in an Actor
- [getrawmetatable](../Metatable/getrawmetatable.md): gives the metatable that the raw calls use
