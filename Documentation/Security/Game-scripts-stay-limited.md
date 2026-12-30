# Game scripts stay limited

The scripts of the game run next to yours in one Luau VM. They must not get the functions or the rights of the executor.

**Security** | [Security](../README.md#security) | no global function, counted in the Security score

## What this protects

Your files and your account from the game itself. If a game script finds `writefile`, `request` or `hookfunction`, every game that you join can use them, and it also sees that you use an executor.

## Behavior

- A game script gets nil for the name of each executor function. finalUNC reads the names in the globals of a real game script and not through `getrenv`, because `getrenv` can give another table.
- A value in `getgenv` does not appear there. finalUNC adds one random name and removes it.
- A game script cannot read `ScreenGui.OnTopOfCoreBlur`, which only Roblox scripts may read. In the finalUNC lobby, a script of the game tries it on a new object. Its error in the console is the correct result.
- A thread with identity 2 cannot use what only Roblox scripts may use. Two checks set the identity of their own thread to 2, and then try `UserInputService:GetPlatform` and a write to `RobloxLocked` of a new object. Both must fail.
- If the executor cannot change the identity, these two checks are skipped. If it has neither the rights of a Roblox script nor real files, there is nothing to protect and nothing here counts.

## How to build it

1. Make a new table for the executor globals, with the globals of the game as its `__index`.
2. Leave the Roblox `loadstring` in the main state, and register your own only in the executor globals.
3. Let `setthreadidentity` change the capabilities of the thread together with the number.

> [!WARNING]
> Never turn off the permission check of Roblox for the full process. It gives each game script the rights of a core script.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Game scripts stay limited"}}
```

**Core checks (5)**

<details>
<summary>executor functions are hidden from game scripts</summary>

**Expected:** a game script gets nil when it reads the name of an executor function, such as getgenv, hookfunction, writefile or request

**How to fix:** Put the functions in the global table of the executor, not in the globals of the main Luau state. The executor table can use the game globals as its \_\_index, but never the other way

</details>
<details>
<summary>new executor globals stay out of the game</summary>

**Expected:** a value that a script puts in getgenv is not there for a game script

**How to fix:** Make a new table for the executor globals. If getgenv returns the global table of the main state, each game script can read and change the values of your scripts

</details>
<details>
<summary>a game script cannot use game:HttpGet</summary>

**Expected:** in the finalUNC lobby, a game script that reads game.HttpGet gets an error or nil, and no function

**How to fix:** Answer the name HttpGet in the metamethods of game only for threads of the executor. With it, a game script can send web requests from the PC of the user

</details>
<details>
<summary>the game has its own loadstring</summary>

**Expected:** loadstring in a game script is not the loadstring of the executor

**How to fix:** Keep the loadstring of Roblox in the main state, which does not compile code on the client. Register your own version only in the executor globals

</details>
<details>
<summary>a game script cannot read a protected property</summary>

**Expected:** a script of the lobby gets an error when it reads ScreenGui.OnTopOfCoreBlur, which only Roblox scripts can use

**How to fix:** Give the rights only to the threads of your own scripts. This error is gone when a patch turns off the permission check of Roblox for the full process, and then each game script has full rights

</details>

**Edge cases (2)**

<details>
<summary>identity 2 cannot call Roblox methods</summary>

**Expected:** UserInputService:GetPlatform, which only core scripts can call, raises an error at identity 2

**How to fix:** There are two possible causes. setthreadidentity changes the identity number but not the capabilities of the thread, or the executor turned off the permission check of Roblox for all threads. The second one gives each game script full rights. Set the capabilities on your own threads only

</details>
<details>
<summary>identity 2 cannot write protected properties</summary>

**Expected:** a write to RobloxLocked, which only plugins and core scripts can change, raises an error at identity 2

**How to fix:** Change the capabilities of the thread together with its identity. Do not patch the property check of Roblox, because the patch also applies to game scripts

</details>
<!-- checks:end -->

## See also

- [Game globals stay separate](../Vulnerabilities/Game-globals-stay-separate.md): deeper paths from the game to the executor
- [getrenv](../Environment/getrenv.md): the globals of the game
- [setthreadidentity](../Reflection/setthreadidentity.md): the rights of one thread
