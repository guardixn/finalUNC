# writefileasync

Does the work of `writefile`, but only the calling thread waits. Use it for large files, so the game does not freeze.

**Optional** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
writefileasync(Path: string, Data: string): ()
```

## Example

```luau
writefileasync("example-big.txt", string.rep("a", 100000))
print(#readfile("example-big.txt")) -- 100000
delfile("example-big.txt")
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The file. The path starts at the workspace folder |
| `Data` | `string` | The new content. It can hold any bytes |

## Behavior

- The file is complete when the next line runs.
- Old content is replaced, and the extension filter of `writefile` applies.
- If the parent folder is missing, some executors make it and others raise an error.
- The result is not defined if two threads write to one file at the same time.
- Errors arrive in the calling thread, so `pcall` catches them.

## Errors

| When | What happens |
| --- | --- |
| `Data` is missing or a table | An error, and the old file stays as it is |
| The path leaves the workspace | An error |
| The extension is blocked | The same as for `writefile` |

## How to build it

Use the queue of `readfileasync`. Check the arguments, the path and the extension before you start the worker, and resume the caller after the file is closed.

> [!WARNING]
> `lua_tolstring` returns a pointer into a Luau string. While the thread waits, the garbage collector can free it. Copy the bytes into a `std::string` before you yield, or keep the string with `lua_ref`.

Send write errors, such as a full disk, back to the caller.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"writefileasync"}}
```

**Core checks (2)**

<details>
<summary>file is complete when the call returns</summary>

**Expected:** readfile directly after the call gives all 525 binary bytes

**How to fix:** Resume the calling thread only after the file is closed. Write with the size from luaL\_checklstring in binary mode

</details>
<details>
<summary>replaces longer content</summary>

**Expected:** a file with 200 bytes contains exactly the 5 new bytes after the second write

**How to fix:** Open the file with std::ios::trunc, CREATE\_ALWAYS or "wb"

</details>

**Edge cases (2)**

<details>
<summary>data stays alive during the write</summary>

**Expected:** 1 MiB of data that nothing else refers to is stored correctly while another thread makes garbage

**How to fix:** Copy the bytes into a std::string before you yield, or keep the Luau string alive with lua\_ref. The pointer from lua\_tolstring is not valid after the garbage collector frees the string

</details>
<details>
<summary>wrong data raises an error and keeps the file</summary>

**Expected:** a table or no data raises an error in the calling thread, and the old content stays

**How to fix:** Check all arguments with luaL\_checklstring before you start the worker. A worker thread cannot raise a Luau error

</details>
<!-- checks:end -->

## See also

- [`writefile`](writefile.md): the same without a yield
- [`readfileasync`](readfileasync.md): reads a file in the same way
- [`appendfileasync`](appendfileasync.md): adds to the end in the same way
