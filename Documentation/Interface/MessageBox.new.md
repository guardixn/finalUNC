# MessageBox.new

Makes a message box with your own button texts and tells the script which one the user clicked. This library is rare, and we found no public documentation of an executor for it. Use [messagebox](messagebox.md) for scripts that must run everywhere.

**Extra** | [Interface](../README.md#interface)

## Syntax

```luau
MessageBox.new(Options: {[string]: any}): MessageBox
```

## Example

```luau
local Box = MessageBox.new({
    Title = "My script",
    Text = "Which team?",
    Buttons = {"Red", "Blue"},
    Duration = 30,
    Callback = function(Choice)
        print(Choice) --> Red, Blue, Closed or TimedOut
    end
})

Box:Show()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Options.Title` | `string?` | The title of the box |
| `Options.Text` | `string?` | The text in the box |
| `Options.Icon` | `any?` | A value of `MessageBox.Icons`: `Error`, `Question`, `Warning` or `Information` |
| `Options.Buttons` | `{string}?` | The texts of the buttons. Without it, there is one `Ok` button. |
| `Options.Duration` | `number?` | The seconds until the box closes by itself |
| `Options.Yield` | `boolean?` | Whether `Show` waits for the choice. The default is `true`. |
| `Options.Callback` | `((Choice: string) -> ())?` | Runs with the choice |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Box` | `MessageBox` | An object with the methods `Show()`, `Close()` and `OnChoice(Callback)` |

## Behavior

- `MessageBox.new` only makes the object. `Show` opens the window and starts the time of `Duration`.
- With `Yield = true`, `Show` returns after the choice. With `false`, it returns at once.
- One box gives one choice.
- If you set a function with `OnChoice` after `Callback`, some executors run both and others only the newer one.

### Choices

| Choice | Reason |
| --- | --- |
| The text of a button | The user clicked it |
| `Closed` | The user closed the window |
| `ForceClosed` | The script called `Close` |
| `TimedOut` | `Duration` ended |
| `InternalError` | The window could not open |

## Errors

None for options of the correct type. Each option can be left out.

## How to build it

1. Copy the options in `new` and check their types there.
2. In `Show`, open the window on a worker thread with its own message loop.
3. Send the first of these events through one function: a click, the end of `Duration`, `Close`, or the close button of the window. Set a flag, so that each later event is ignored.
4. Queue the callback to the scheduler. Never call Luau from the thread of the window.

Common mistakes:

- The timer starts in `new`, so a box that was never shown gives `TimedOut`.
- The timer continues after `Close` and sends a second choice.

> [!NOTE]
> Checks that open a window are off by default and run only with `Prompt = true`. The function gets a result only after your click on one of three buttons, because a timer without a window gives the same choices to a script.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"MessageBox.new"}}
```

**Core checks (5)**

<details>
<summary>a click gives the text of the button</summary>

**Expected:** a click on one of three buttons gives the choice with the text of this button

**How to fix:** Send the text from Buttons to the callback, not its number. Keep the list of texts with the box while it is open

</details>
<details>
<summary>makes a box and does not show it</summary>

**Expected:** the result is an object that accepts OnChoice, and no choice comes without Show, also not TimedOut after the Duration

**How to fix:** Return an object with Show, Close and OnChoice. Only save the options in new, and open the window and start the timer in Show

</details>
<details>
<summary>Duration ends the box</summary>

**Expected:** a box with Duration 1 gives the choice TimedOut, and Show with Yield returns after that

**How to fix:** Start a timer in Show. When it ends, close the window, send TimedOut to the callback, and resume the thread that called Show

</details>
<details>
<summary>the game continues while the box is open</summary>

**Expected:** at least 5 frames run while a box with Duration 2 is open

**How to fix:** Open the window on a worker thread. A message loop on the thread of the scheduler stops each script and each frame

</details>
<details>
<summary>Close gives ForceClosed</summary>

**Expected:** with Yield false, Show returns at once, and Close then sends ForceClosed to the function from OnChoice

**How to fix:** Return from Show directly when Yield is false. In Close, end the window and send ForceClosed through the same path as a button

</details>

**Edge cases (3)**

<details>
<summary>each option can be left out</summary>

**Expected:** MessageBox.new accepts a table that has only Duration

**How to fix:** Give each option a start value: one Ok button, Yield true, and an empty Title and Text. lua\_getfield gives nil for a missing option

</details>
<details>
<summary>one box gives one choice</summary>

**Expected:** after Close, the end of the Duration does not send a second choice

**How to fix:** Stop the timer in Close, or set a flag that the first choice sets and each later choice checks

</details>
<details>
<summary>has the four icons</summary>

**Expected:** MessageBox.Icons has Error, Question, Warning and Information

**How to fix:** Add the table Icons next to new, with these four names. The values can be text or the MB\_ICON numbers

</details>
<!-- checks:end -->

## See also

- [messagebox](messagebox.md): the standard function with fixed buttons
