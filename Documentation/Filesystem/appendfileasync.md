# appendfileasync

Does the work of `appendfile`, but only the calling thread waits.

**Optional** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
appendfileasync(Path: string, Data: string): ()
```

## Example

```luau
writefile("example-log.txt", "su")
appendfileasync("example-log.txt", "ccess")
print(readfile("example-log.txt")) -- success
delfile("example-log.txt")
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The file. The path starts at the workspace folder |
| `Data` | `string` | The bytes to add |

## Behavior

- The data is in the file when the next line runs.
- The new data follows directly after the old content, without a line break.
- Calls in one thread keep their order. The order of calls from several threads is not defined.
- No source says what happens if the file does not exist, so make it first.
- Errors arrive in the calling thread, so `pcall` catches them.

## Errors

| When | What happens |
| --- | --- |
| `Data` is missing or a table | An error, and the file stays as it is |
| The path leaves the workspace | An error |
| The extension is blocked | The same as for `appendfile` |

## How to build it

Use the design of `writefileasync`: check everything, copy the bytes, write on a worker, and resume the caller after the file is closed.

> [!TIP]
> Use one queue for each file, or one worker for all writes. With several workers, two appends to one file change places or mix.

Open the file with `std::ios::app`. A read of the old content and a full write lose data if two calls run at the same time.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"appendfileasync"}}
```

**Core checks (2)**

<details>
<summary>adds text at the end</summary>

**Expected:** su plus ccess gives success as soon as the call returns

**How to fix:** Open the file with std::ios::app, and resume the calling thread only after the file is closed

</details>
<details>
<summary>keeps every old and new byte</summary>

**Expected:** 525 binary bytes plus the same 525 bytes give exactly 1050 bytes

**How to fix:** Copy the data with its size before you yield, and write it in binary mode. Do not read the old content and write it again

</details>

**Edge cases (2)**

<details>
<summary>keeps the order of 20 appends</summary>

**Expected:** 20 appends from one thread, one after the other, are all in the file in the same order

**How to fix:** Resume the caller after its own write is finished. If you resume it early, two workers write at the same time and the order changes

</details>
<details>
<summary>wrong data raises an error and keeps the file</summary>

**Expected:** a table or no data raises an error in the calling thread, and the old content stays

**How to fix:** Check all arguments with luaL\_checklstring before you start the worker. A worker thread cannot raise a Luau error

</details>
<!-- checks:end -->

## See also

- [`appendfile`](appendfile.md): the same without a yield
- [`writefileasync`](writefileasync.md): replaces the content
- [`readfileasync`](readfileasync.md): reads a file in the same way
