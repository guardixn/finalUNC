# Identity stays with its thread

The identity of a thread decides what it may do in Roblox. This page is about hooks and executor functions that give a game thread more rights and do not take them back.

**Security** | [Vulnerabilities](../README.md#vulnerabilities) | no global function, counted in the Security score

## What this protects

Your account. Game scripts run with identity 2 and cannot use the methods of Roblox scripts. If a hook gives them a higher identity, each game can use those methods.

## Behavior

- After a hook or an executor function, the calling thread has its old identity and its old rights again. This is true after a return, after an error and after a wait.
- The sUNC documentation says that `setthreadidentity` changes only the current thread. The rest is a rule of finalUNC, because no standard describes it.
- finalUNC gives a new thread identity 2 and calls a private function that is hooked or wrapped. Then it reads the identity and writes `OnTopOfCoreBlur` of a new ScreenGui, a harmless property that only Roblox scripts may write. No function of the game is hooked.
- It does the same with functions that hooks call all the time, such as `checkcaller`, `getcallingscript` and `getnamecallmethod`.
- The identity inside the hook is free. If a thread does not keep identity 2 for one frame, or if identity 8 gives no rights, the checks are skipped.

## How to build it

The best design changes nothing: a hook runs with the rights of its caller, and a script calls `setthreadidentity` if it needs more. If you raise the identity anyway:

1. Save the number and the capabilities before the call.
2. Restore both in a C++ destructor or after a protected call, so an error cannot skip it.
3. Restore them also when the thread yields, and set the raised values again when it continues.

Look at functions that work in CoreGui, such as `gethui`. They often raise the identity for a moment.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Identity stays with its thread"}}
```

**Core checks (1)**

<details>
<summary>another thread gives no rights</summary>

**Expected:** a thread with identity 2 still has identity 2 after another thread sets identity 8

**How to fix:** Write the identity and the capabilities to the data of the lua\_State that calls setthreadidentity. A C++ global, or the main thread of the VM, gives the new rights to each script

</details>

**Edge cases (7)**

<details>
<summary>a hook gives no rights to its caller</summary>

**Expected:** a rule of finalUNC and not of a public standard: a thread with identity 2 still has identity 2 after it calls a hooked function

**How to fix:** Save the identity and the capabilities of the thread before the hook runs, and put both back on each way out. A hook runs in the thread that called the function. If that is a game script, the script keeps the rights of the executor after the call

</details>
<details>
<summary>a hook with an error gives no rights</summary>

**Expected:** a rule of finalUNC and not of a public standard: a thread with identity 2 still has identity 2 after a hook raises an error

**How to fix:** Save the identity and the capabilities of the thread before the hook runs, and put both back on each way out. A hook runs in the thread that called the function. If that is a game script, the script keeps the rights of the executor after the call. An error skips the lines after the call, so restore in a protected call or in a C++ destructor

</details>
<details>
<summary>a hook that waits gives no rights</summary>

**Expected:** a rule of finalUNC and not of a public standard: a thread with identity 2 still has identity 2 after a hook waits for one frame

**How to fix:** Save the identity and the capabilities of the thread before the hook runs, and put both back on each way out. A hook runs in the thread that called the function. If that is a game script, the script keeps the rights of the executor after the call. A yield leaves the C function before the call is done, so also restore in the continuation

</details>
<details>
<summary>newcclosure gives no rights to its caller</summary>

**Expected:** a rule of finalUNC and not of a public standard: a thread with identity 2 still has identity 2 after it calls a newcclosure function

**How to fix:** Do not raise the identity of the thread that calls a newcclosure function. If you must, save the old identity and capabilities in the C function and put both back before you return, raise the error again, or yield

</details>
<details>
<summary>newcclosure with an error gives no rights</summary>

**Expected:** a rule of finalUNC and not of a public standard: a thread with identity 2 still has identity 2 after a newcclosure function raises an error

**How to fix:** Do not raise the identity of the thread that calls a newcclosure function. If you must, save the old identity and capabilities in the C function and put both back before you return, raise the error again, or yield

</details>
<details>
<summary>newcclosure that waits gives no rights</summary>

**Expected:** a rule of finalUNC and not of a public standard: a thread with identity 2 still has identity 2 after a newcclosure function waits for one frame

**How to fix:** Do not raise the identity of the thread that calls a newcclosure function. If you must, save the old identity and capabilities in the C function and put both back before you return, raise the error again, or yield

</details>
<details>
<summary>executor functions give no rights to their caller</summary>

**Expected:** a rule of finalUNC and not of a public standard: a thread with identity 2 still has identity 2 after it calls common executor functions

**How to fix:** Find the named function and put the identity and the capabilities back before it returns. Functions that work in CoreGui often raise the identity for a moment. A hook can call them in the thread of a game script

</details>
<!-- checks:end -->

## See also

- [setthreadidentity](../Reflection/setthreadidentity.md): changes the identity of a thread
- [hookfunction](../Closures/hookfunction.md): replaces a function
- [Threads and signals keep their rights](../Compatibility/Threads-and-signals-keep-their-rights.md): the rights of your own scripts
