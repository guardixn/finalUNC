# readfileasync

Does the work of `readfile`, but only the calling thread waits. Use it for large files, so the game does not freeze.

**Optional** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
readfileasync(Path: string): string
```

## Example

```luau
writefile("example-big.txt", string.rep("a", 100000))
print(#readfileasync("example-big.txt")) -- 100000
print((pcall(readfileasync, "example-missing.txt"))) -- false
delfile("example-big.txt")
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The file. The path starts at the workspace folder |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `string` | The content of the file |

## Behavior

- The next line runs after the file is read.
- Several threads can read at the same time, and each one gets its own file.
- You cannot call it where a yield is not allowed, such as in a `table.sort` callback.
- Some executors always wait for a frame, and others can return at once for a small file.
- Errors arrive in the calling thread, so `pcall` catches them.

## Errors

| When | What happens |
| --- | --- |
| The file does not exist, or the path is a folder | An error |
| The path leaves the workspace | An error |
| `Path` is missing or a table | An error |

## How to build it

1. On the Luau thread, check the argument, resolve the path, keep the thread alive with `lua_ref`, and yield.
2. On a worker, read the file into a `std::string`.
3. Put the result in a queue.
4. In a job of the scheduler, push the bytes with `lua_pushlstring` and resume the thread, or use `lua_resumeerror` for a failure. Release the reference.

> [!WARNING]
> The worker must never touch the `lua_State`. The VM is not made for two threads, and Roblox crashes at a random time.

- If the worker finds an error and only stops, the script waits forever.
- Keep the thread and the result in one object for each request. One global variable mixes two reads.
- An empty file is a finished read. Use a separate flag for "not ready".
- Check that the thread is still alive before you resume it.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"readfileasync"}}
```

**Core checks (2)**

<details>
<summary>keeps every byte</summary>

**Expected:** 525 bytes with zero bytes, byte 26, all line breaks and invalid UTF-8 come back without a change

**How to fix:** Keep the bytes in a std::string or std::vector with a size, read in binary mode, and push them with lua\_pushlstring on the Luau thread

</details>
<details>
<summary>missing file raises an error in the caller</summary>

**Expected:** pcall around readfileasync catches an error if the file does not exist

**How to fix:** Send the error to the waiting thread with lua\_resumeerror. If the worker only stops, or raises the error in another thread, the script waits forever

</details>

**Edge cases (2)**

<details>
<summary>empty file gives an empty string</summary>

**Expected:** a file with zero bytes gives an empty string, and the thread continues

**How to fix:** Do not use an empty buffer as the sign for not ready yet. Use a separate flag

</details>
<details>
<summary>ten reads at the same time do not mix</summary>

**Expected:** each of ten threads gets the content of its own file

**How to fix:** Keep the thread, the path and the result in one object for each request. One global result or one global waiting thread mixes them

</details>
<!-- checks:end -->

## See also

- [`readfile`](readfile.md): the same without a yield
- [`writefileasync`](writefileasync.md): writes a file in the same way
- [`loadfileasync`](loadfileasync.md): loads a Luau file in the same way
