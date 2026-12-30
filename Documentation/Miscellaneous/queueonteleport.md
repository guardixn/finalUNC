# queueonteleport

Stores Luau code that runs after the next teleport. A teleport ends all scripts, so a script uses this function to start itself again in the new place.

**Standard** | [Miscellaneous](../README.md#miscellaneous) | Also named `queue_on_teleport`, `queueteleport`, `syn.queue_on_teleport`, `queue_on_tp`, `queueontp`

## Syntax

```luau
queueonteleport(Code: string): ()
```

## Example

```luau
queueonteleport([[
    if not game:IsLoaded() then
        game.Loaded:Wait()
    end

    print("hello from the new place")
]])

game:GetService("TeleportService"):Teleport(game.PlaceId) --> hello from the new place (after the teleport)
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Code` | `string` | The Luau source code to run in the new place. |

## Behavior

- The code runs one time, after the client has loaded the new place.
- Each call adds one code, and all of them run.
- The code runs in a new Lua state. Variables, connections and objects of the old place do not exist there. Write the data into the code, or save it in a file.
- The code can start before the game has loaded. Wait for `game.Loaded` when you need the character or the map.
- No document defines where an error in the code shows, and if the queue is empty after the teleport.

## Errors

A missing code, or one that is not a string, raises an error.

## How to build it

1. Keep a list in the native module. The teleport destroys the DataModel and each Luau table.
2. Wait until the new DataModel is ready.
3. Compile each code, and run it in its own thread with the globals and the identity of a normal script.

One text variable in place of a list keeps only the last code. A function that runs the code at once is wrong too.

The checks add only a comment, such as `-- Kdwqmzo`, and one line that sets a value in `shared`. They put the old queue back when [getteleportqueue](getteleportqueue.md) and [clearqueueonteleport](clearqueueonteleport.md) exist. A list that nobody runs passes these checks too, so a good result is shown as skipped. With `Teleport = true` in `shared.finalUNC`, the checks prove the real behavior:

1. The first run queues code that writes a random word to files in the folder `finalUNC`. Then it teleports to the same place.
2. Run finalUNC again with the same setting after the game has loaded. This run reads the files, shows the result and does not teleport.

The teleport carries the random word as teleport data, and the scripts of the game can read it.

> [!WARNING]
> Without a working `getteleportqueue`, the test cannot save the code that already waits, and `clearqueueonteleport` removes it. The test then prints a warning and waits 10 seconds. To keep the code, leave the game or run `shared.finalUNC.Teleport = false` in this time.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"queueonteleport"}}
```

**Core checks (2)**

<details>
<summary>adds the code to the queue</summary>

**Expected:** a call with a text raises no error and does not give the text back. If getteleportqueue exists, it has the code after the call

**How to fix:** Read the text with luaL\_checklstring, append a copy to a list in the native part of the executor, and return 0 from the C function. getteleportqueue must return the same list

</details>
<details>
<summary>runs the code after a teleport</summary>

**Expected:** the queued code runs in the new game session and can write a file

**How to fix:** Keep the queue outside the Lua state, because the teleport destroys that state. After the new DataModel is ready, compile each code and run it in a new thread with the globals of the executor

</details>

**Edge cases (4)**

<details>
<summary>does not run the code before the teleport</summary>

**Expected:** code that sets a value in shared does not run in the first quarter of a second after the call

**How to fix:** Only store the text. Compile and run it after the teleport, when the new DataModel is ready

</details>
<details>
<summary>keeps each queued code in order</summary>

**Expected:** two calls give two entries, and the first one stays first

**How to fix:** Store the codes in a list and append each new one at the end. One text variable keeps only the last code

</details>
<details>
<summary>rejects a missing code</summary>

**Expected:** queueonteleport(nil) raises an error

**How to fix:** Read the argument with luaL\_checklstring. Without the check, the text nil can enter the queue and raise a syntax error after the teleport

</details>
<details>
<summary>runs each queued code</summary>

**Expected:** two codes that were queued before one teleport both run

**How to fix:** Store the codes in a list and run each entry in its own thread. One text variable keeps only the last code

</details>
<!-- checks:end -->

## See also

- [clearqueueonteleport](clearqueueonteleport.md)
- [getteleportqueue](getteleportqueue.md)
