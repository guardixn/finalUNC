# readfileasync

Does the work of `readfile`, but only the calling thread waits. Use it for large files, so the game does not freeze.

**Extended** | Filesystem

## Syntax

```luau
readfileasync(Path: string): string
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

## Example

```luau
writefile("example-big.txt", string.rep("a", 100000))
print(#readfileasync("example-big.txt")) -- 100000
print((pcall(readfileasync, "example-missing.txt"))) -- false
delfile("example-big.txt")
```

## Notes for executor developers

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

These checks count only after Roblox has loaded a file that `writefile` made. See [how finalUNC proves that a file is real](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| keeps every byte | Core | 525 bytes with zero bytes, byte 26, all line breaks and invalid UTF-8 come back without a change | Keep the bytes in a std::string or std::vector with a size, read in binary mode, and push them with lua_pushlstring on the Luau thread |
| missing file raises an error in the caller | Core | pcall around readfileasync catches an error if the file does not exist | Send the error to the waiting thread with lua_resumeerror. If the worker only stops, or raises the error in another thread, the script waits forever |
| empty file gives an empty string | Strict | a file with zero bytes gives an empty string, and the thread continues | Do not use an empty buffer as the sign for not ready yet. Use a separate flag |
| ten reads at the same time do not mix | Strict | each of ten threads gets the content of its own file | Keep the thread, the path and the result in one object for each request. One global result or one global waiting thread mixes them |
<!-- checks:end -->

## See also

- [`readfile`](readfile.md): the same without a yield
- [`writefileasync`](writefileasync.md): writes a file in the same way
- [`loadfileasync`](loadfileasync.md): loads a Luau file in the same way
