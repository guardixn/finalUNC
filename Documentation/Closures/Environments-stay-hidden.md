# Environments stay hidden

A script can call `getfenv` with a function of the executor. This check makes sure that it gets nothing private back. An executor that runs parts of itself in Luau can leak its internal functions this way.

**Standard** | [Closures](../README.md#closures)

## Syntax

```luau
getfenv(ExecutorFunction): {[string]: any}
```

## Example

```luau
print(getfenv(getgenv) == getfenv(0)) --> true
print(pcall(setfenv, getgenv, {})) --> false, and an error message
```

## Parameters

The check asks `getfenv` about each function of the executor that finalUNC knows. It calls only a few common ones, such as `clonefunction` and `loadstring`: two times with a wrong argument and then with a right one.

## Behavior

- `getfenv` of a native function gives the globals of the calling thread, the same table as `getfenv(0)`.
- `setfenv` of a native function raises an error.
- `getfenv` of an executor function that is written in Luau gives a table with public names only: names that are also in `getgenv()`, in `getrenv()` or in the script itself.

An executor function may be a Luau function, because no standard forbids it. The report has a note with the number of these functions. But at least one common function must be native, and it must still work after an error. A set of Luau functions around those of Roblox has no private environment that could leak, so it gets no credit here. A function from `coroutine.wrap` is native too, but its first error ends it.

## Errors

`setfenv` with a native function raises an error. This is the normal behavior of Luau.

## How to build it

- **Native functions.** Register each function with `lua_pushcclosurek`. `getfenv` then never sees a private table.
- **Luau functions.** Load them with the public environment, or call `setfenv` with the table that `getgenv` returns before you give them to scripts. Pass internal values as upvalues.
- **Your own `getfenv`.** If you replace it, for example because of `setstackhidden`, give `L->gt` for each C function, like the original.

> [!WARNING]
> Upvalues are not a safe place either: `debug.getupvalues` shows them for Luau functions. Only native code keeps a value private.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Environments stay hidden"}}
```

**Core checks (2)**

<details>
<summary>has native functions</summary>

**Expected:** at least one common function, such as clonefunction or loadstring, is a C function for debug.info of a game script, raises an error for a wrong argument each time, and still works after that

**How to fix:** Register the functions of the executor with lua\_pushcclosurek, and check the arguments with luaL\_checktype. getfenv shows the environment of each Luau function, and only a C function has nothing to show. A list of Luau wrappers around the functions of Roblox is not an executor. A function from coroutine.wrap is a C function too, but it ends with its first error

</details>
<details>
<summary>getfenv shows no private values</summary>

**Expected:** getfenv of an executor function gives a table without any key that the script does not already know

**How to fix:** A script that gets your private environment can read and replace your internal functions. Register native C functions, or set the environment of each Luau function to the table that getgenv returns

</details>

**Edge cases (2)**

<details>
<summary>native functions have the environment of the caller</summary>

**Expected:** getfenv of a C function gives the same table as getfenv(0)

**How to fix:** In Luau, getfenv gives L-\>gt for each C function. If you replace getfenv, keep this rule and do not return the env field of the closure

</details>
<details>
<summary>setfenv refuses native functions</summary>

**Expected:** setfenv with a C function of the executor raises an error, as in Luau

**How to fix:** Do not replace setfenv with a version that writes the env field of a C closure. The error is in luaB\_setfenv

</details>
<!-- checks:end -->

## See also

- [`newcclosure`](newcclosure.md): wraps a Luau function in a C closure that behaves the same
- [`setstackhidden`](setstackhidden.md): hides a function from the call stack, so stack functions skip it
- [`isexecutorclosure`](isexecutorclosure.md): tells whether the executor or one of its scripts made the function
- [`getgenv`](../Environment/getgenv.md): returns the global table that all scripts and threads of the executor share
