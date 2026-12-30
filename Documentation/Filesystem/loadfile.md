# loadfile

Compiles a Luau file from the workspace folder and returns it as a function. The file does not run until you call the function.

**Standard** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
loadfile(Path: string, ChunkName: string?): (((...any) -> ...any)?, string?)
```

## Example

```luau
writefile("example-add.lua", "local A, B = ... return A + B")

local Add = loadfile("example-add.lua")

print(Add(2, 3)) -- 5
delfile("example-add.lua")
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The Luau file. The extension does not matter |
| `ChunkName` | `string?` | The name that errors show. Not every executor has this argument |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Chunk` | `((...any) -> ...any)?` | The compiled function |
| `Problem` | `string?` | The message, if the file does not compile |

## Behavior

- The function receives its arguments in `...` and returns all results of the file.
- The file sees the values in `getgenv()`, but not the local variables of your script.
- Each call reads and compiles the file again.
- An empty file gives a function that does nothing.
- An error while the file runs goes to the code that calls the function.

## Errors

| When | What happens |
| --- | --- |
| The file has a syntax error | `nil` and a message, or an error |
| The file does not exist | An error, or `nil` and a message |
| The path leaves the workspace | An error |

## How to build it

Read the file with the code of `readfile`, then do the same as `loadstring`:

```cpp
size_t Size = 0;
char* Bytecode = luau_compile(Source.data(), Source.size(), &Options, &Size);
int Failed = luau_load(L, ChunkName, Bytecode, Size, 0);
free(Bytecode);

if (Failed)
{
    lua_pushnil(L);
    lua_insert(L, -2);
    return 2;
}

return 1;
```

> [!WARNING]
> Always compile the content, also if it looks like bytecode. The VM does not verify bytecode, so a crafted file can read and write the memory of the client. A look at the first byte is not enough: bytecode versions 9 to 13 start with a white space character.

- `L` must be the thread that called `loadfile`. A thread of the game has the wrong globals.
- Check that the read worked. The compiler accepts an empty text, so a missing file can look like a correct function.
- Use the path check of `readfile`. A file that is not Luau only gives a syntax error, so nobody notices an open boundary here.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"loadfile"}}
```

**Core checks (4)**

<details>
<summary>function gets its arguments and returns the result</summary>

**Expected:** a file with return 10 + ... gives 11 for the argument 1 and 15 for the argument 5

**How to fix:** Compile the text with luau\_compile, load it with luau\_load, and return the closure that is on the stack. Do not call it and return its result

</details>
<details>
<summary>does not run the file</summary>

**Expected:** no line of the file runs before the script calls the returned function

**How to fix:** Return the closure that luau\_load pushes, and do not call it. Only dofile runs the file

</details>
<details>
<summary>file sees the executor globals</summary>

**Expected:** the file can read a value from getgenv() by its global name

**How to fix:** Load the closure in the lua\_State of the caller, or in a thread with the same global table. The env argument 0 of luau\_load means the globals of that thread

</details>
<details>
<summary>missing file gives no function</summary>

**Expected:** an error, or nil and a message, if the file does not exist

**How to fix:** Check the result of the read before you compile. The compiler accepts an empty text and gives a function that does nothing

</details>

**Edge cases (6)**

<details>
<summary>keeps nil arguments and all results</summary>

**Expected:** three arguments with nil at the ends arrive as three, and three results with a nil in the middle come back

**How to fix:** Return the closure itself. If you wrap it, forward lua\_gettop(L) arguments and use LUA\_MULTRET for the results

</details>
<details>
<summary>syntax error gives no function</summary>

**Expected:** an error, or nil and a message that is not empty, for a file that does not compile

**How to fix:** luau\_load returns 1 and leaves the message on the stack. Push nil before the message and return 2 values, or call lua\_error. Do not return the message as the first value

</details>
<details>
<summary>reads the file again on each call</summary>

**Expected:** after the file changes, a new loadfile gives the new code, and the old function keeps the old code

**How to fix:** Do not keep compiled files in a table with the path as the key

</details>
<details>
<summary>empty file gives a function without results</summary>

**Expected:** a file with zero bytes gives a function that returns nothing

**How to fix:** An empty text is a correct Luau program. Do not treat a size of 0 as a failed read

</details>
<details>
<summary>second argument names the chunk</summary>

**Expected:** with =Settings as argument 2, the function works and its source name is Settings

**How to fix:** Pass argument 2 as the chunk name of luau\_load. Errors and debug.info then show this name and not the path

</details>
<details>
<summary>error in the file reaches the caller</summary>

**Expected:** loadfile succeeds, and the call of the function raises the error from the file

**How to fix:** Return the closure without a wrapper that hides errors. The error belongs to the thread that calls the function

</details>
<!-- checks:end -->

## See also

- [`dofile`](dofile.md): loads the file and runs it
- [`loadfileasync`](loadfileasync.md): the same, but only the calling thread waits
- [`loadstring`](../Closures/loadstring.md): compiles source text that is not in a file
- [`readfile`](readfile.md): reads the file as text
