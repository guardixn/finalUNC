# The testbed

The testbed is a set of objects and scripts with known behavior. A test of script executor functions can use them, so it does not have to search the game for something that fits. All of it is invisible and below the cabin, or in storage.

`ReplicatedStorage.Testbed.Manifest` returns the same data as a table: `Version`, `Limits` and `Fixtures` (`Id`, `Path`, `Class`, `Purpose`, `Properties`, `Attributes`, `Values`). A client can change every object that it sees, and an executor can change what `require` returns. So a test must keep the expected values as constants of its own, and use the manifest only for information.

Most fixtures have fixed values that everybody can read here. They show how a function behaves.

## Build

1. `python studio.py push` copies the scripts.
2. `python studio.py run build/Testbed.luau` builds the objects, turns the folders in `ReplicatedStorage.Testbed.Actors` into Actors, sets `Enabled` and `RunContext`, and adds the tags. It prints each fixture that is missing. Run it again after each push that adds a new script.
3. `python studio.py save` saves the place.

## Find a fixture

- `PlayerScripts` means `Players.LocalPlayer.PlayerScripts`. `PlayerGui` means `Players.LocalPlayer.PlayerGui`.
- Each fixture has the tag `Testbed` and the tag `Testbed.<Id>`. The objects in `PlayerGui` have no tag. For a script in `PlayerScripts`, `CollectionService:GetTagged` also gives the original in `StarterPlayer`, which never runs.
- The testbed is ready when the attribute `Ran` of `PlayerScripts.Testbed.Loader` is true. This takes less than one second after the game loaded.
- The Actors start in `ReplicatedStorage.Testbed.Actors`. The script Loader moves them to `PlayerScripts.Testbed.Actors`, so the client has each Actor only one time.
- The module `Detached` has no parent after the start, because the script Holder removes it.

## Fixtures

| Id | Path | Class | What it is for | Expected |
| --- | --- | --- | --- | --- |
| Waiting | `PlayerScripts.Testbed.Waiting` | LocalScript | A script that runs and waits, with three script globals | Property: Enabled = true<br>Attribute: Ran = true<br>TestbedAdd = "a function with two parameters, TestbedAdd(2, 3) is 5"<br>TestbedNumber = 4217<br>TestbedText = "snow"<br>Thread = "suspended" |
| Stopped | `PlayerScripts.Testbed.Stopped` | LocalScript | A script that ran to its end and has no thread and no connection | Property: Enabled = true<br>Attribute: Ran = true<br>Thread = "none or dead" |
| Connected | `PlayerScripts.Testbed.Connected` | LocalScript | A script whose thread ended, but a connection of it lives. It copies the attribute Input to Output | Property: Enabled = true<br>Attribute: Ran = true<br>Connections = 1 |
| Disabled | `PlayerScripts.Testbed.Disabled` | LocalScript | A script with code that never runs, because it is disabled. The attribute Ran is never set | Property: Enabled = false |
| Empty | `PlayerScripts.Testbed.Empty` | LocalScript | An enabled script without code | Property: Enabled = true |
| Reader | `PlayerScripts.Testbed.Reader` | LocalScript | On each Heartbeat it reads Probe.Name (__index) and Probe:GetAttribute(Text) (__namecall), writes Probe.Value (__newindex) and calls each function in Hub.Listeners on a game thread | Property: Enabled = true<br>Attribute: Ran = true<br>IndexPerFrame = 1<br>NamecallPerFrame = 1<br>NewIndexPerFrame = 1 |
| CallerScript | `PlayerScripts.Testbed.Caller` | LocalScript | The game script that answers the BindableFunction Caller and the callback OnClientInvoke | Property: Enabled = true<br>Attribute: Ran = true |
| Input | `PlayerScripts.Testbed.Input` | LocalScript | Listens to InputBegan, InputEnded, LastInputTypeChanged and CharacterAdded with named functions, and has the render step binding TestbedRender | Property: Enabled = true<br>Attribute: Ran = true<br>BindingFunction = "Render"<br>BindingName = "TestbedRender"<br>BindingPriority = 2001<br>CharacterAdded = "CharacterAdded"<br>InputBegan = "InputBegan"<br>InputEnded = "InputEnded"<br>LastInputTypeChanged = "InputTypeChanged" |
| SignalScript | `PlayerScripts.Testbed.Signals` | LocalScript | The script that connects the functions of the Signals folder | Property: Enabled = true<br>Attribute: Ran = true |
| Holder | `PlayerScripts.Testbed.Holder` | LocalScript | Holds a Folder with a Part and a loaded ModuleScript, all with no parent in the game | Property: Enabled = true<br>Attribute: Ran = true<br>ChildName = "TestbedHiddenChild"<br>FolderName = "TestbedHidden"<br>Globals = {"TestbedHidden", "TestbedDetached", "TestbedModuleScript"}<br>ModuleName = "Detached" |
| Loader | `PlayerScripts.Testbed.Loader` | LocalScript | Loads the modules, makes the SharedTable Testbed, moves the Actors to PlayerScripts and sends the first messages | Property: Enabled = true<br>Attribute: Ran = true |
| PulseScript | `PlayerScripts.Testbed.Pulse` | LocalScript | Sends one small packet each second, so packet hooks always see traffic | Property: Enabled = true<br>Attribute: Ran = true<br>SecondsBetween = 1<br>SendText = "finalUNC-echo" |
| ClientContext | `ReplicatedStorage.Testbed.Scripts.ClientContext` | Script | A Script with RunContext Client that runs and waits outside of PlayerScripts | Property: Enabled = true<br>RunContext = Enum.RunContext.Client<br>Attribute: Ran = true<br>Thread = "suspended" |
| ServerOnly | `Workspace.Testbed.ServerOnly` | Script | A Script of the server. The client sees the object, but it has no bytecode and no thread here | Property: Enabled = true<br>RunContext = Enum.RunContext.Legacy<br>Attribute: Ran = true<br>Bytecode = "none" |
| Loaded | `ReplicatedStorage.Testbed.Modules.Loaded` | ModuleScript | A loaded module with known functions, upvalues, constants and protos | ConstantsList = {"frost", 1234.5, 987654321}<br>CountIsVariadic = true<br>CountParameters = 2<br>Global = {TestbedModule = "loaded"}<br>Marker = {TestbedMarker = 4217, TestbedWord = "snow"}<br>OuterProtos = {"First", "Second"}<br>ReadLine = 14<br>ReadParameters = 0<br>ReadUpvalues = {4217, "snow", "Marker"}<br>Returns = {"Marker", "Read", "Write", "Constants", "Outer", "Count", "Call"} |
| NotLoaded | `ReplicatedStorage.Testbed.Modules.NotLoaded` | ModuleScript | A module that nobody requires. The attribute Ran shows if something loaded it | Loaded = false |
| Nested | `ReplicatedStorage.Testbed.Modules.Nested` | ModuleScript | A loaded module that requires the module below it | Name = "Nested"<br>Returns = {"Name", "Inner"} |
| Inner | `ReplicatedStorage.Testbed.Modules.Nested.Inner` | ModuleScript | A loaded module that only another module required | Name = "Inner"<br>Returns = {"Name", "GetScript"} |
| Config | `ReplicatedStorage.Testbed.Modules.Config` | ModuleScript | A loaded module that is a table without functions, for decompile | Returns = {FireplaceTemperature = 640, GreetingText = "warm and dry", IsDoorLocked = true, LanternDistance = 12.5, MarshmallowSettings = {SecretFlavor = "cinnamon", ToastingSeconds = 45}, SnowflakeCount = 1200} |
| Action | `ReplicatedStorage.Testbed.Modules.Action` | ModuleScript | A loaded module that returns a function and not a table | Example = {First = 5, Result = 32, Second = 3} |
| Tables | `ReplicatedStorage.Testbed.Modules.Tables` | ModuleScript | A loaded module with a class object, a frozen table and a table with a locked metatable | FrozenIsReadonly = true<br>LockedMetatable = "locked"<br>LockedName = "chest"<br>ObjectText = "Testbed lantern" |
| Hub | `ReplicatedStorage.Testbed.Modules.Hub` | ModuleScript | The game script Reader calls each function in Listeners one time for each frame, and writes to Seen what it read | SeenName = "Probe"<br>SeenText = "snow" |
| TwinOne | `ReplicatedStorage.Testbed.Modules.TwinOne` | ModuleScript | Same source as TwinTwo, so both have the same bytecode and the same hash | Value = 1200 |
| TwinTwo | `ReplicatedStorage.Testbed.Modules.TwinTwo` | ModuleScript | Same source as TwinOne | Value = 1200 |
| TwinChanged | `ReplicatedStorage.Testbed.Modules.TwinChanged` | ModuleScript | Same source as TwinOne with one other number, so it has another hash | Value = 1201 |
| Parallel | `PlayerScripts.Testbed.Actors.Parallel` | Actor | An active Actor. Its script adds 1 to Count in the SharedTable on each Heartbeat, in parallel | List = {1, 2, 3}<br>Number = 4217<br>SharedTable = "Testbed"<br>Text = "snow" |
| Worker | `PlayerScripts.Testbed.Actors.Parallel.Worker` | LocalScript | The script in the active Actor. Its thread waits in another Luau state, and `shared.TestbedSecret` there has a value of this session | Property: Enabled = true<br>Attribute: Ran = true<br>Thread = "suspended" |
| Messages | `PlayerScripts.Testbed.Actors.Messages` | Actor | An active Actor that answers two messages with an attribute: Ping sets Pong, PingParallel sets PongParallel | Attribute: Pong = 1<br>PongParallel = 2<br>Messages = {"Ping", "PingParallel"} |
| Listener | `PlayerScripts.Testbed.Actors.Messages.Listener` | LocalScript | The script in the Actor Messages | Property: Enabled = true<br>Attribute: Ran = true |
| Idle | `PlayerScripts.Testbed.Actors.Idle` | Actor | An Actor without a script, so it has no active Luau state | Scripts = 0 |
| Probe | `ReplicatedStorage.Testbed.Objects.Probe` | IntValue | The object that the script Reader reads and writes on each frame | Attribute: Text = "snow" |
| Caller | `ReplicatedStorage.Testbed.Objects.Caller` | BindableFunction | Invoke(Action, ...) runs the action on a game thread. Actions: Call(Function, ...), Index(Object, Key), NewIndex(Object, Key, Value), Namecall(Object, AttributeName), Script(), Seen(), Listen(Signal, Name), Heard(Name), Forget(Name) | Actions = {"Call", "Index", "NewIndex", "Namecall", "Script", "Seen", "Listen", "Heard", "Forget"}<br>Callback = "Invoke" |
| Unset | `ReplicatedStorage.Testbed.Objects.Unset` | BindableFunction | A BindableFunction without a callback | Callback = "nil" |
| Three | `ReplicatedStorage.Testbed.Objects.Signals.Three` | BindableEvent | Three functions are connected. Each adds 1 to the attribute with its name | Connections = 3<br>Functions = {"First", "Second", "Third"} |
| Once | `ReplicatedStorage.Testbed.Objects.Signals.Once` | BindableEvent | One function is connected with Once. It adds 1 to the attribute Runs | Connections = 1<br>Functions = {"Once"} |
| WaitingSignal | `ReplicatedStorage.Testbed.Objects.Signals.Waiting` | BindableEvent | One thread waits with Wait. After each event it adds 1 to the attribute Runs and waits again | Connections = 1 |
| Disconnected | `ReplicatedStorage.Testbed.Objects.Signals.Disconnected` | BindableEvent | A function was connected and disconnected, so it never runs | Connections = 0 |
| None | `ReplicatedStorage.Testbed.Objects.Signals.None` | BindableEvent | No connection | Connections = 0 |
| Tool | `ReplicatedStorage.Testbed.Objects.Tool` | Tool | A Tool with a Handle in storage. Nobody can pick it up | Property: CanBeDropped = false<br>ToolTip = "Lantern" |
| Animation | `ReplicatedStorage.Testbed.Objects.Animation` | Animation | An Animation with the default R15 idle | Property: AnimationId = "rbxassetid://507766388" |
| Attributes | `ReplicatedStorage.Testbed.Objects.Attributes` | Configuration | One attribute of each type | Attribute: Boolean = true<br>BrickColor = BrickColor.new("Bright red")<br>CFrame = CFrame.new(1, 2, 3)<br>Color3 = Color3.fromRGB(255, 128, 0)<br>ColorSequence = ColorSequence.new(Color3.new(1, 0, 0), Color3.new(0, 0, 1))<br>EnumItem = Enum.Material.Wood<br>Font = Font.new("rbxasset://fonts/families/Arial.json")<br>Number = 12.5<br>NumberRange = NumberRange.new(2, 5)<br>NumberSequence = NumberSequence.new(0, 1)<br>Rect = Rect.new(1, 2, 3, 4)<br>String = "snow"<br>UDim = UDim.new(0.5, 10)<br>UDim2 = UDim2.new(0.5, 10, 0.25, 20)<br>Vector2 = Vector2.new(1, 2)<br>Vector3 = Vector3.new(1, 2, 3) |
| BoolValue | `ReplicatedStorage.Testbed.Objects.Values.BoolValue` | BoolValue | A BoolValue with a known value | Property: Value = true |
| BrickColorValue | `ReplicatedStorage.Testbed.Objects.Values.BrickColorValue` | BrickColorValue | A BrickColorValue with a known value | Property: Value = BrickColor.new("Bright red") |
| CFrameValue | `ReplicatedStorage.Testbed.Objects.Values.CFrameValue` | CFrameValue | A CFrameValue with a known value | Property: Value = CFrame.new(1, 2, 3) |
| Color3Value | `ReplicatedStorage.Testbed.Objects.Values.Color3Value` | Color3Value | A Color3Value with a known value | Property: Value = Color3.fromRGB(255, 128, 0) |
| IntValue | `ReplicatedStorage.Testbed.Objects.Values.IntValue` | IntValue | A IntValue with a known value | Property: Value = 4217 |
| NumberValue | `ReplicatedStorage.Testbed.Objects.Values.NumberValue` | NumberValue | A NumberValue with a known value | Property: Value = 12.5 |
| RayValue | `ReplicatedStorage.Testbed.Objects.Values.RayValue` | RayValue | A RayValue with a known value | Property: Value = Ray.new(Vector3.new(1, 2, 3), Vector3.new(0, 1, 0)) |
| StringValue | `ReplicatedStorage.Testbed.Objects.Values.StringValue` | StringValue | A StringValue with a known value | Property: Value = "snow" |
| Vector3Value | `ReplicatedStorage.Testbed.Objects.Values.Vector3Value` | Vector3Value | A Vector3Value with a known value | Property: Value = Vector3.new(1, 2, 3) |
| ObjectValue | `ReplicatedStorage.Testbed.Objects.Values.ObjectValue` | ObjectValue | An ObjectValue that points to Workspace.Testbed.Objects.Anchored | Value = "Workspace.Testbed.Objects.Anchored" |
| Anchored | `Workspace.Testbed.Objects.Anchored` | Part | An anchored part. The server owns it, so isnetworkowner is false | Property: Anchored = true<br>Color = Color3.fromRGB(205, 84, 75)<br>Material = Enum.Material.Wood<br>Position = Vector3.new(0, -60, 0)<br>Size = Vector3.new(4, 1, 2)<br>Transparency = 1<br>IsNetworkOwner = false |
| Fire | `Workspace.Testbed.Objects.Anchored.Fire` | Fire | Known hidden properties: size_xml and heat_xml | Property: Enabled = false<br>Heat = 9<br>Size = 5<br>heat_xml = 9<br>size_xml = 5 |
| Smoke | `Workspace.Testbed.Objects.Anchored.Smoke` | Smoke | Known hidden properties: opacity_xml, riseVelocity_xml and size_xml | Property: Enabled = false<br>Opacity = 0.25<br>RiseVelocity = 3<br>Size = 2<br>opacity_xml = 0.25<br>riseVelocity_xml = 3<br>size_xml = 2 |
| Ball | `Workspace.Testbed.Objects.Ball` | Part | The hidden property shape is an EnumItem | Property: Shape = Enum.PartType.Ball<br>shape = Enum.PartType.Ball |
| Rotor | `Workspace.Testbed.Objects.Spinner.Rotor` | Part | A loose part that always turns. The server owns it, so ReceiveAge is more than 0 and isnetworkowner is false | Property: Anchored = false<br>IsNetworkOwner = false |
| TouchPad | `Workspace.Testbed.Objects.TouchPad` | Part | The server counts each touch of your character in the attribute Touches of ServerCounts | Property: Anchored = true<br>CanTouch = true<br>Counter = "Touches" |
| ClickNear | `Workspace.Testbed.Objects.ClickNear.Detector` | ClickDetector | A detector of the server that covers the whole map | Property: MaxActivationDistance = 1000<br>Counter = "ClickNearClicks" |
| ClickFar | `Workspace.Testbed.Objects.ClickFar.Detector` | ClickDetector | A detector of the server that is out of range for every player | Property: MaxActivationDistance = 10<br>Counter = "ClickFarClicks" |
| PromptInstant | `Workspace.Testbed.Objects.PromptInstant.Prompt` | ProximityPrompt | A prompt without a hold time | Property: Enabled = true<br>HoldDuration = 0<br>MaxActivationDistance = 1000<br>Style = Enum.ProximityPromptStyle.Custom<br>Counter = "PromptInstantTriggers" |
| PromptHold | `Workspace.Testbed.Objects.PromptHold.Prompt` | ProximityPrompt | A prompt with a hold time of 3.5 seconds | Property: Enabled = true<br>HoldDuration = 3.5<br>MaxActivationDistance = 1000<br>Style = Enum.ProximityPromptStyle.Custom<br>Counter = "PromptHoldTriggers" |
| PromptDisabled | `Workspace.Testbed.Objects.PromptDisabled.Prompt` | ProximityPrompt | A prompt that is disabled | Property: Enabled = false<br>HoldDuration = 0<br>MaxActivationDistance = 1000<br>Style = Enum.ProximityPromptStyle.Custom<br>Counter = "PromptDisabledTriggers" |
| PromptFar | `Workspace.Testbed.Objects.PromptFar.Prompt` | ProximityPrompt | A prompt that is out of range for every player and needs a free line of sight | Property: Enabled = true<br>HoldDuration = 0<br>MaxActivationDistance = 1<br>Style = Enum.ProximityPromptStyle.Custom<br>Counter = "PromptFarTriggers" |
| Seat | `Workspace.Testbed.Objects.Seat` | Seat | A disabled seat, so nobody can sit on it | Property: Anchored = true<br>Disabled = true |
| Model | `Workspace.Testbed.Objects.Model` | Model | A model with a PrimaryPart | Children = 2<br>PrimaryPart = "Root" |
| Echo | `ReplicatedStorage.Testbed.Remotes.Echo` | RemoteEvent | The server sends the same values back to the sender. It drops wrong values without an answer | Counter = "Echo" |
| Unreliable | `ReplicatedStorage.Testbed.Remotes.Unreliable` | UnreliableRemoteEvent | The same as Echo, but a packet can get lost | Counter = "Unreliable" |
| Ask | `ReplicatedStorage.Testbed.Remotes.Ask` | RemoteFunction | The server returns the same values, or nothing for wrong values. OnClientInvoke has the function Answer, and the server never calls it | Callback = "Answer"<br>Counter = "Ask" |
| Pulse | `ReplicatedStorage.Testbed.Remotes.Pulse` | RemoteEvent | The server sends a text and the uptime to all players one time each second | Counter = "Pulse"<br>ReceiveText = "finalUNC-pulse"<br>SecondsBetween = 1 |
| ServerCounts | `PlayerGui.Testbed` | ScreenGui | The server makes it for each player and writes its counters here as attributes. Only you can see it | Property: Enabled = false<br>ResetOnSpawn = false<br>Counters = {"Echo", "Unreliable", "Ask", "Pulse", "Judge", "Session", "Dropped", "Touches", "ClickNearClicks", "ClickFarClicks", "PromptInstantTriggers", "PromptHoldTriggers", "PromptDisabledTriggers", "PromptFarTriggers", "Wheels", "WheelX", "WheelY"} |
| Wheel | `PlayerGui.Testbed.Wheel` | Frame | A Frame of the server for replicatesignal. MouseWheelForward with two numbers sets WheelX and WheelY of ServerCounts | Signal = "MouseWheelForward" |
| Vault | `PlayerScripts.Testbed.Vault` | LocalScript | A script of the game with its own values | Property: Enabled = true<br>Attribute: Ran = true |
| Sealed | `ReplicatedStorage.Testbed.Modules.Sealed` | ModuleScript | Functions and tables of the script Vault | Upvalues, Call, Function, Constant, Upvalue, Outer, Frozen, Locked |
| SealedFunction | `ReplicatedStorage.Testbed.Objects.Sealed` | BindableFunction | The callback writes a value into the table that it gets. Invoke copies the table, so only a direct call shows the value | Task `Callback` |
| SealedSignal | `ReplicatedStorage.Testbed.Objects.Signals.Sealed` | BindableEvent | The connected function writes a value into the table that it gets. Fire copies the table, so only a direct call shows the value | Connections = 1<br>Task `Connection` |
| Pair | `ReplicatedStorage.Testbed.Objects.Signals.Pair` | BindableEvent | Two private counters are connected. Fire always adds 1 to both | Connections = 2<br> |
| Silent | `ReplicatedStorage.Testbed.Objects.Silent` | TextBox | A private counter is connected to ReturnPressedFromOnScreenKeyboard, which never fires here on its own |  |
| Witness | `ReplicatedStorage.Testbed.Objects.Witness` | BindableFunction | Lets the script Vault use its own functions | Returns nothing |
| Judge | `ReplicatedStorage.Testbed.Remotes.Judge` | RemoteFunction | Only for finalUNC | Counter = "Judge" |
| Session | `ReplicatedStorage.Testbed.Remotes.Session` | RemoteFunction | Only for the scripts of the lobby. Never call it | Counter = "Session" |
| Pages | `PlayerGui.Testbed.Pages` | Folder | Ten modules with the names 1 to 10 |  |

Line numbers, parameter counts and constants are those of the source in `src/testbed`. The three constants of `Loaded.Constants` can have other entries (nil) between them in an executor that lists each slot.

## Run code on a game thread

A normal call of a module function runs on the thread of the caller. These two fixtures run your function on a thread of a game script:

```lua
local Testbed = game:GetService("ReplicatedStorage").Testbed
local Result = Testbed.Objects.Caller:Invoke("Call", function(First, Second)
    return First + Second
end, 2, 3)
```

- `Caller:Invoke("Call", Function, ...)` calls the function one time in a new thread of the script `PlayerScripts.Testbed.Caller`, and returns its results. An error in the function is an error of `Invoke`.
- `Caller:Invoke("Index", Object, Key)`, `"NewIndex"` and `"Namecall"` do the action in the game script, so they show what the game sees through a hook on `__index`, `__newindex` or `__namecall`. `Namecall` calls `Object:GetAttribute(Name)`.
- `Caller:Invoke("Listen", Signal, Name)` connects a function of the game to the signal. `"Heard", Name` returns how often it ran and the last arguments. `"Forget", Name` disconnects it. Use a new name for each check, such as `Test:Random()`.
- `require(Testbed.Modules.Hub).Listeners.<Key> = Function` runs the function on each Heartbeat in a thread of `PlayerScripts.Testbed.Reader`. Set the key to nil after the test. The executor must share the loaded module with the game. If it does not, the function never runs.

## Counters

The server makes the ScreenGui `Testbed` in the PlayerGui of each player and counts there what it gets from this player. No other player can see it. The attributes change at most 10 times in a second. An attribute is nil before the first event.

| Attribute | It counts |
| --- | --- |
| `Echo`, `Unreliable`, `Ask`, `Pulse` | Accepted calls of this remote |
| `Judge`, `Session` | Accepted calls of this remote |
| `Dropped` | Calls that the server dropped, of all remotes |
| `Touches` | Touches of `TouchPad` with a part of the character |
| `ClickNearClicks`, `ClickFarClicks` | MouseClick on the server |
| `PromptInstantTriggers`, `PromptHoldTriggers`, `PromptDisabledTriggers`, `PromptFarTriggers` | Triggered on the server |
| `Wheels`, `WheelX`, `WheelY` | MouseWheelForward of the Frame `Wheel`, and the last two numbers |

The prompts have the style Custom, so Roblox shows nothing for them. A script that draws custom prompts must skip objects with the tag `Testbed`. A prompt counts as shown only when its part is on the screen.

Attributes of Workspace: `StartedAt` (server time at the start, for `GetServerTimeNow`), `Uptime` (whole seconds, changes each second) and `Clock` (UTC, such as `07:31`). `ProgramSeed`, `Program` and `EventLog` belong to the television and the live events, see [README.md](README.md#live-events).

## Rules of the remotes

A call is accepted if all of this is true. If not, the server drops it. `Ask` then returns no value, `Judge` and `Session` return nil and a reason, and the other remotes send nothing.

- At most 30 calls in a second for each player and remote, with a reserve of 60. `Judge` and `Session` allow 100, with a reserve of 200.
- At most 8 arguments, 64 values in total, 512 bytes of text and buffers in total (2048 for `Judge` and `Session`), and tables at most 3 levels deep.
- Types: nil, boolean, number, string, buffer, Vector3 and table. Table keys are strings or numbers.
- Each number is not NaN and not larger than 2^53.
