return {
    Version = 2,
    Limits = {
        CallsPerSecond = 30,
        JudgeCallsPerSecond = 100,
        Arguments = 8,
        Depth = 3,
        Entries = 64,
        Bytes = 512,
        LargestNumber = 2 ^ 53,
        WrongAnswers = 20,
        ClosedSeconds = 60
    },
    Fixtures = {
        {
            Id = "Waiting",
            Path = "PlayerScripts.Testbed.Waiting",
            Class = "LocalScript",
            Purpose = "A script that runs and waits, with three script globals",
            Properties = {
                Enabled = true
            },
            Attributes = {
                Ran = true
            },
            Values = {
                TestbedNumber = 4217,
                TestbedText = "snow",
                TestbedAdd = "a function with two parameters, TestbedAdd(2, 3) is 5",
                Thread = "suspended"
            }
        },
        {
            Id = "Stopped",
            Path = "PlayerScripts.Testbed.Stopped",
            Class = "LocalScript",
            Purpose = "A script that ran to its end and has no thread and no connection",
            Properties = {
                Enabled = true
            },
            Attributes = {
                Ran = true
            },
            Values = {
                Thread = "none or dead"
            }
        },
        {
            Id = "Connected",
            Path = "PlayerScripts.Testbed.Connected",
            Class = "LocalScript",
            Purpose = "A script whose thread ended, but a connection of it lives. It copies the attribute Input to Output",
            Properties = {
                Enabled = true
            },
            Attributes = {
                Ran = true
            },
            Values = {
                Connections = 1
            }
        },
        {
            Id = "Disabled",
            Path = "PlayerScripts.Testbed.Disabled",
            Class = "LocalScript",
            Purpose = "A script with code that never runs, because it is disabled. The attribute Ran is never set",
            Properties = {
                Enabled = false
            }
        },
        {
            Id = "Empty",
            Path = "PlayerScripts.Testbed.Empty",
            Class = "LocalScript",
            Purpose = "An enabled script without code",
            Properties = {
                Enabled = true
            }
        },
        {
            Id = "Reader",
            Path = "PlayerScripts.Testbed.Reader",
            Class = "LocalScript",
            Purpose = "On each Heartbeat it reads Probe.Name (__index) and Probe:GetAttribute(Text) (__namecall), writes Probe.Value (__newindex) and calls each function in Hub.Listeners on a game thread",
            Properties = {
                Enabled = true
            },
            Attributes = {
                Ran = true
            },
            Values = {
                IndexPerFrame = 1,
                NamecallPerFrame = 1,
                NewIndexPerFrame = 1
            }
        },
        {
            Id = "CallerScript",
            Path = "PlayerScripts.Testbed.Caller",
            Class = "LocalScript",
            Purpose = "The game script that answers the BindableFunction Caller and the callback OnClientInvoke",
            Properties = {
                Enabled = true
            },
            Attributes = {
                Ran = true
            }
        },
        {
            Id = "Input",
            Path = "PlayerScripts.Testbed.Input",
            Class = "LocalScript",
            Purpose = "Listens to InputBegan, InputEnded, LastInputTypeChanged and CharacterAdded with named functions, and has the render step binding TestbedRender",
            Properties = {
                Enabled = true
            },
            Attributes = {
                Ran = true
            },
            Values = {
                InputBegan = "InputBegan",
                InputEnded = "InputEnded",
                LastInputTypeChanged = "InputTypeChanged",
                CharacterAdded = "CharacterAdded",
                BindingName = "TestbedRender",
                BindingPriority = 2001,
                BindingFunction = "Render"
            }
        },
        {
            Id = "SignalScript",
            Path = "PlayerScripts.Testbed.Signals",
            Class = "LocalScript",
            Purpose = "The script that connects the functions of the Signals folder",
            Properties = {
                Enabled = true
            },
            Attributes = {
                Ran = true
            }
        },
        {
            Id = "Holder",
            Path = "PlayerScripts.Testbed.Holder",
            Class = "LocalScript",
            Purpose = "Holds a Folder with a Part and a loaded ModuleScript, all with no parent in the game",
            Properties = {
                Enabled = true
            },
            Attributes = {
                Ran = true
            },
            Values = {
                FolderName = "TestbedHidden",
                ChildName = "TestbedHiddenChild",
                ModuleName = "Detached",
                Globals = {"TestbedHidden", "TestbedDetached", "TestbedModuleScript"}
            }
        },
        {
            Id = "Loader",
            Path = "PlayerScripts.Testbed.Loader",
            Class = "LocalScript",
            Purpose = "Loads the modules, makes the SharedTable Testbed, moves the Actors to PlayerScripts and sends the first messages",
            Properties = {
                Enabled = true
            },
            Attributes = {
                Ran = true
            }
        },
        {
            Id = "PulseScript",
            Path = "PlayerScripts.Testbed.Pulse",
            Class = "LocalScript",
            Purpose = "Sends one small packet each second, so packet hooks always see traffic",
            Properties = {
                Enabled = true
            },
            Attributes = {
                Ran = true
            },
            Values = {
                SendText = "finalUNC-echo",
                SecondsBetween = 1
            }
        },
        {
            Id = "ClientContext",
            Path = "ReplicatedStorage.Testbed.Scripts.ClientContext",
            Class = "Script",
            Purpose = "A Script with RunContext Client that runs and waits outside of PlayerScripts",
            Properties = {
                Enabled = true,
                RunContext = Enum.RunContext.Client
            },
            Attributes = {
                Ran = true
            },
            Values = {
                Thread = "suspended"
            }
        },
        {
            Id = "ServerOnly",
            Path = "Workspace.Testbed.ServerOnly",
            Class = "Script",
            Purpose = "A Script of the server. The client sees the object, but it has no bytecode and no thread here",
            Properties = {
                Enabled = true,
                RunContext = Enum.RunContext.Legacy
            },
            Attributes = {
                Ran = true
            },
            Values = {
                Bytecode = "none"
            }
        },
        {
            Id = "Loaded",
            Path = "ReplicatedStorage.Testbed.Modules.Loaded",
            Class = "ModuleScript",
            Purpose = "A loaded module with known functions, upvalues, constants and protos",
            Values = {
                Returns = {"Marker", "Read", "Write", "Constants", "Outer", "Count", "Call"},
                Global = {TestbedModule = "loaded"},
                Marker = {TestbedMarker = 4217, TestbedWord = "snow"},
                ReadUpvalues = {4217, "snow", "Marker"},
                ReadLine = 14,
                ReadParameters = 0,
                ConstantsList = {"frost", 1234.5, 987654321},
                OuterProtos = {"First", "Second"},
                CountParameters = 2,
                CountIsVariadic = true
            }
        },
        {
            Id = "NotLoaded",
            Path = "ReplicatedStorage.Testbed.Modules.NotLoaded",
            Class = "ModuleScript",
            Purpose = "A module that nobody requires. The attribute Ran shows if something loaded it",
            Values = {
                Loaded = false
            }
        },
        {
            Id = "Nested",
            Path = "ReplicatedStorage.Testbed.Modules.Nested",
            Class = "ModuleScript",
            Purpose = "A loaded module that requires the module below it",
            Values = {
                Returns = {"Name", "Inner"},
                Name = "Nested"
            }
        },
        {
            Id = "Inner",
            Path = "ReplicatedStorage.Testbed.Modules.Nested.Inner",
            Class = "ModuleScript",
            Purpose = "A loaded module that only another module required",
            Values = {
                Returns = {"Name", "GetScript"},
                Name = "Inner"
            }
        },
        {
            Id = "Config",
            Path = "ReplicatedStorage.Testbed.Modules.Config",
            Class = "ModuleScript",
            Purpose = "A loaded module that is a table without functions, for decompile",
            Values = {
                Returns = {FireplaceTemperature = 640, SnowflakeCount = 1200, LanternDistance = 12.5, GreetingText = "warm and dry", IsDoorLocked = true, MarshmallowSettings = {ToastingSeconds = 45, SecretFlavor = "cinnamon"}}
            }
        },
        {
            Id = "Action",
            Path = "ReplicatedStorage.Testbed.Modules.Action",
            Class = "ModuleScript",
            Purpose = "A loaded module that returns a function and not a table",
            Values = {
                Example = {First = 5, Second = 3, Result = 32}
            }
        },
        {
            Id = "Tables",
            Path = "ReplicatedStorage.Testbed.Modules.Tables",
            Class = "ModuleScript",
            Purpose = "A loaded module with a class object, a frozen table and a table with a locked metatable",
            Values = {
                ObjectText = "Testbed lantern",
                FrozenIsReadonly = true,
                LockedMetatable = "locked",
                LockedName = "chest"
            }
        },
        {
            Id = "Hub",
            Path = "ReplicatedStorage.Testbed.Modules.Hub",
            Class = "ModuleScript",
            Purpose = "The game script Reader calls each function in Listeners one time for each frame, and writes to Seen what it read",
            Values = {
                SeenName = "Probe",
                SeenText = "snow"
            }
        },
        {
            Id = "TwinOne",
            Path = "ReplicatedStorage.Testbed.Modules.TwinOne",
            Class = "ModuleScript",
            Purpose = "Same source as TwinTwo, so both have the same bytecode and the same hash",
            Values = {
                Value = 1200
            }
        },
        {
            Id = "TwinTwo",
            Path = "ReplicatedStorage.Testbed.Modules.TwinTwo",
            Class = "ModuleScript",
            Purpose = "Same source as TwinOne",
            Values = {
                Value = 1200
            }
        },
        {
            Id = "TwinChanged",
            Path = "ReplicatedStorage.Testbed.Modules.TwinChanged",
            Class = "ModuleScript",
            Purpose = "Same source as TwinOne with one other number, so it has another hash",
            Values = {
                Value = 1201
            }
        },
        {
            Id = "Parallel",
            Path = "PlayerScripts.Testbed.Actors.Parallel",
            Class = "Actor",
            Purpose = "An active Actor. Its script adds 1 to Count in the SharedTable on each Heartbeat, in parallel",
            Values = {
                SharedTable = "Testbed",
                Number = 4217,
                Text = "snow",
                List = {1, 2, 3}
            }
        },
        {
            Id = "Worker",
            Path = "PlayerScripts.Testbed.Actors.Parallel.Worker",
            Class = "LocalScript",
            Purpose = "The script in the active Actor. Its thread waits in another Luau state, and shared.TestbedSecret there has a value of this session",
            Properties = {
                Enabled = true
            },
            Attributes = {
                Ran = true
            },
            Values = {
                Thread = "suspended"
            }
        },
        {
            Id = "Messages",
            Path = "PlayerScripts.Testbed.Actors.Messages",
            Class = "Actor",
            Purpose = "An active Actor that answers two messages with an attribute: Ping sets Pong, PingParallel sets PongParallel",
            Attributes = {
                Pong = 1,
                PongParallel = 2
            },
            Values = {
                Messages = {"Ping", "PingParallel"}
            }
        },
        {
            Id = "Listener",
            Path = "PlayerScripts.Testbed.Actors.Messages.Listener",
            Class = "LocalScript",
            Purpose = "The script in the Actor Messages",
            Properties = {
                Enabled = true
            },
            Attributes = {
                Ran = true
            }
        },
        {
            Id = "Idle",
            Path = "PlayerScripts.Testbed.Actors.Idle",
            Class = "Actor",
            Purpose = "An Actor without a script, so it has no active Luau state",
            Values = {
                Scripts = 0
            }
        },
        {
            Id = "Probe",
            Path = "ReplicatedStorage.Testbed.Objects.Probe",
            Class = "IntValue",
            Purpose = "The object that the script Reader reads and writes on each frame",
            Attributes = {
                Text = "snow"
            }
        },
        {
            Id = "Caller",
            Path = "ReplicatedStorage.Testbed.Objects.Caller",
            Class = "BindableFunction",
            Purpose = "Invoke(Action, ...) runs the action on a game thread. Actions: Call(Function, ...), Index(Object, Key), NewIndex(Object, Key, Value), Namecall(Object, AttributeName), Script(), Seen(), Listen(Signal, Name), Heard(Name), Forget(Name)",
            Values = {
                Callback = "Invoke",
                Actions = {"Call", "Index", "NewIndex", "Namecall", "Script", "Seen", "Listen", "Heard", "Forget"}
            }
        },
        {
            Id = "Unset",
            Path = "ReplicatedStorage.Testbed.Objects.Unset",
            Class = "BindableFunction",
            Purpose = "A BindableFunction without a callback",
            Values = {
                Callback = "nil"
            }
        },
        {
            Id = "Three",
            Path = "ReplicatedStorage.Testbed.Objects.Signals.Three",
            Class = "BindableEvent",
            Purpose = "Three functions are connected. Each adds 1 to the attribute with its name",
            Values = {
                Connections = 3,
                Functions = {"First", "Second", "Third"}
            }
        },
        {
            Id = "Once",
            Path = "ReplicatedStorage.Testbed.Objects.Signals.Once",
            Class = "BindableEvent",
            Purpose = "One function is connected with Once. It adds 1 to the attribute Runs",
            Values = {
                Connections = 1,
                Functions = {"Once"}
            }
        },
        {
            Id = "WaitingSignal",
            Path = "ReplicatedStorage.Testbed.Objects.Signals.Waiting",
            Class = "BindableEvent",
            Purpose = "One thread waits with Wait. After each event it adds 1 to the attribute Runs and waits again",
            Values = {
                Connections = 1
            }
        },
        {
            Id = "Disconnected",
            Path = "ReplicatedStorage.Testbed.Objects.Signals.Disconnected",
            Class = "BindableEvent",
            Purpose = "A function was connected and disconnected, so it never runs",
            Values = {
                Connections = 0
            }
        },
        {
            Id = "None",
            Path = "ReplicatedStorage.Testbed.Objects.Signals.None",
            Class = "BindableEvent",
            Purpose = "No connection",
            Values = {
                Connections = 0
            }
        },
        {
            Id = "Tool",
            Path = "ReplicatedStorage.Testbed.Objects.Tool",
            Class = "Tool",
            Purpose = "A Tool with a Handle in storage. Nobody can pick it up",
            Properties = {
                CanBeDropped = false,
                ToolTip = "Lantern"
            }
        },
        {
            Id = "Animation",
            Path = "ReplicatedStorage.Testbed.Objects.Animation",
            Class = "Animation",
            Purpose = "An Animation with the default R15 idle",
            Properties = {
                AnimationId = "rbxassetid://507766388"
            }
        },
        {
            Id = "Attributes",
            Path = "ReplicatedStorage.Testbed.Objects.Attributes",
            Class = "Configuration",
            Purpose = "One attribute of each type",
            Attributes = {
                Boolean = true,
                BrickColor = BrickColor.new("Bright red"),
                CFrame = CFrame.new(1, 2, 3),
                Color3 = Color3.fromRGB(255, 128, 0),
                ColorSequence = ColorSequence.new(Color3.new(1, 0, 0), Color3.new(0, 0, 1)),
                EnumItem = Enum.Material.Wood,
                Font = Font.new("rbxasset://fonts/families/Arial.json"),
                Number = 12.5,
                NumberRange = NumberRange.new(2, 5),
                NumberSequence = NumberSequence.new(0, 1),
                Rect = Rect.new(1, 2, 3, 4),
                String = "snow",
                UDim = UDim.new(0.5, 10),
                UDim2 = UDim2.new(0.5, 10, 0.25, 20),
                Vector2 = Vector2.new(1, 2),
                Vector3 = Vector3.new(1, 2, 3)
            }
        },
        {
            Id = "BoolValue",
            Path = "ReplicatedStorage.Testbed.Objects.Values.BoolValue",
            Class = "BoolValue",
            Purpose = "A BoolValue with a known value",
            Properties = {
                Value = true
            }
        },
        {
            Id = "BrickColorValue",
            Path = "ReplicatedStorage.Testbed.Objects.Values.BrickColorValue",
            Class = "BrickColorValue",
            Purpose = "A BrickColorValue with a known value",
            Properties = {
                Value = BrickColor.new("Bright red")
            }
        },
        {
            Id = "CFrameValue",
            Path = "ReplicatedStorage.Testbed.Objects.Values.CFrameValue",
            Class = "CFrameValue",
            Purpose = "A CFrameValue with a known value",
            Properties = {
                Value = CFrame.new(1, 2, 3)
            }
        },
        {
            Id = "Color3Value",
            Path = "ReplicatedStorage.Testbed.Objects.Values.Color3Value",
            Class = "Color3Value",
            Purpose = "A Color3Value with a known value",
            Properties = {
                Value = Color3.fromRGB(255, 128, 0)
            }
        },
        {
            Id = "IntValue",
            Path = "ReplicatedStorage.Testbed.Objects.Values.IntValue",
            Class = "IntValue",
            Purpose = "A IntValue with a known value",
            Properties = {
                Value = 4217
            }
        },
        {
            Id = "NumberValue",
            Path = "ReplicatedStorage.Testbed.Objects.Values.NumberValue",
            Class = "NumberValue",
            Purpose = "A NumberValue with a known value",
            Properties = {
                Value = 12.5
            }
        },
        {
            Id = "RayValue",
            Path = "ReplicatedStorage.Testbed.Objects.Values.RayValue",
            Class = "RayValue",
            Purpose = "A RayValue with a known value",
            Properties = {
                Value = Ray.new(Vector3.new(1, 2, 3), Vector3.new(0, 1, 0))
            }
        },
        {
            Id = "StringValue",
            Path = "ReplicatedStorage.Testbed.Objects.Values.StringValue",
            Class = "StringValue",
            Purpose = "A StringValue with a known value",
            Properties = {
                Value = "snow"
            }
        },
        {
            Id = "Vector3Value",
            Path = "ReplicatedStorage.Testbed.Objects.Values.Vector3Value",
            Class = "Vector3Value",
            Purpose = "A Vector3Value with a known value",
            Properties = {
                Value = Vector3.new(1, 2, 3)
            }
        },
        {
            Id = "ObjectValue",
            Path = "ReplicatedStorage.Testbed.Objects.Values.ObjectValue",
            Class = "ObjectValue",
            Purpose = "An ObjectValue that points to Workspace.Testbed.Objects.Anchored",
            Values = {
                Value = "Workspace.Testbed.Objects.Anchored"
            }
        },
        {
            Id = "Anchored",
            Path = "Workspace.Testbed.Objects.Anchored",
            Class = "Part",
            Purpose = "An anchored part. The server owns it, so isnetworkowner is false",
            Properties = {
                Anchored = true,
                Size = Vector3.new(4, 1, 2),
                Position = Vector3.new(0, -60, 0),
                Color = Color3.fromRGB(205, 84, 75),
                Material = Enum.Material.Wood,
                Transparency = 1
            },
            Values = {
                IsNetworkOwner = false
            }
        },
        {
            Id = "Fire",
            Path = "Workspace.Testbed.Objects.Anchored.Fire",
            Class = "Fire",
            Purpose = "Known hidden properties: size_xml and heat_xml",
            Properties = {
                Enabled = false,
                Size = 5,
                Heat = 9
            },
            Values = {
                size_xml = 5,
                heat_xml = 9
            }
        },
        {
            Id = "Smoke",
            Path = "Workspace.Testbed.Objects.Anchored.Smoke",
            Class = "Smoke",
            Purpose = "Known hidden properties: opacity_xml, riseVelocity_xml and size_xml",
            Properties = {
                Enabled = false,
                Opacity = 0.25,
                RiseVelocity = 3,
                Size = 2
            },
            Values = {
                opacity_xml = 0.25,
                riseVelocity_xml = 3,
                size_xml = 2
            }
        },
        {
            Id = "Ball",
            Path = "Workspace.Testbed.Objects.Ball",
            Class = "Part",
            Purpose = "The hidden property shape is an EnumItem",
            Properties = {
                Shape = Enum.PartType.Ball
            },
            Values = {
                shape = Enum.PartType.Ball
            }
        },
        {
            Id = "Rotor",
            Path = "Workspace.Testbed.Objects.Spinner.Rotor",
            Class = "Part",
            Purpose = "A loose part that always turns. The server owns it, so ReceiveAge is more than 0 and isnetworkowner is false",
            Properties = {
                Anchored = false
            },
            Values = {
                IsNetworkOwner = false
            }
        },
        {
            Id = "TouchPad",
            Path = "Workspace.Testbed.Objects.TouchPad",
            Class = "Part",
            Purpose = "The server counts each touch of your character in the attribute Touches of ServerCounts",
            Properties = {
                CanTouch = true,
                Anchored = true
            },
            Values = {
                Counter = "Touches"
            }
        },
        {
            Id = "ClickNear",
            Path = "Workspace.Testbed.Objects.ClickNear.Detector",
            Class = "ClickDetector",
            Purpose = "A detector of the server that covers the whole map",
            Properties = {
                MaxActivationDistance = 1000
            },
            Values = {
                Counter = "ClickNearClicks"
            }
        },
        {
            Id = "ClickFar",
            Path = "Workspace.Testbed.Objects.ClickFar.Detector",
            Class = "ClickDetector",
            Purpose = "A detector of the server that is out of range for every player",
            Properties = {
                MaxActivationDistance = 10
            },
            Values = {
                Counter = "ClickFarClicks"
            }
        },
        {
            Id = "PromptInstant",
            Path = "Workspace.Testbed.Objects.PromptInstant.Prompt",
            Class = "ProximityPrompt",
            Purpose = "A prompt without a hold time",
            Properties = {
                HoldDuration = 0,
                MaxActivationDistance = 1000,
                Enabled = true,
                Style = Enum.ProximityPromptStyle.Custom
            },
            Values = {
                Counter = "PromptInstantTriggers"
            }
        },
        {
            Id = "PromptHold",
            Path = "Workspace.Testbed.Objects.PromptHold.Prompt",
            Class = "ProximityPrompt",
            Purpose = "A prompt with a hold time of 3.5 seconds",
            Properties = {
                HoldDuration = 3.5,
                MaxActivationDistance = 1000,
                Enabled = true,
                Style = Enum.ProximityPromptStyle.Custom
            },
            Values = {
                Counter = "PromptHoldTriggers"
            }
        },
        {
            Id = "PromptDisabled",
            Path = "Workspace.Testbed.Objects.PromptDisabled.Prompt",
            Class = "ProximityPrompt",
            Purpose = "A prompt that is disabled",
            Properties = {
                HoldDuration = 0,
                MaxActivationDistance = 1000,
                Enabled = false,
                Style = Enum.ProximityPromptStyle.Custom
            },
            Values = {
                Counter = "PromptDisabledTriggers"
            }
        },
        {
            Id = "PromptFar",
            Path = "Workspace.Testbed.Objects.PromptFar.Prompt",
            Class = "ProximityPrompt",
            Purpose = "A prompt that is out of range for every player and needs a free line of sight",
            Properties = {
                HoldDuration = 0,
                MaxActivationDistance = 1,
                Enabled = true,
                Style = Enum.ProximityPromptStyle.Custom
            },
            Values = {
                Counter = "PromptFarTriggers"
            }
        },
        {
            Id = "Seat",
            Path = "Workspace.Testbed.Objects.Seat",
            Class = "Seat",
            Purpose = "A disabled seat, so nobody can sit on it",
            Properties = {
                Disabled = true,
                Anchored = true
            }
        },
        {
            Id = "Model",
            Path = "Workspace.Testbed.Objects.Model",
            Class = "Model",
            Purpose = "A model with a PrimaryPart",
            Values = {
                PrimaryPart = "Root",
                Children = 2
            }
        },
        {
            Id = "Echo",
            Path = "ReplicatedStorage.Testbed.Remotes.Echo",
            Class = "RemoteEvent",
            Purpose = "The server sends the same values back to the sender. It drops wrong values without an answer",
            Values = {
                Counter = "Echo"
            }
        },
        {
            Id = "Unreliable",
            Path = "ReplicatedStorage.Testbed.Remotes.Unreliable",
            Class = "UnreliableRemoteEvent",
            Purpose = "The same as Echo, but a packet can get lost",
            Values = {
                Counter = "Unreliable"
            }
        },
        {
            Id = "Ask",
            Path = "ReplicatedStorage.Testbed.Remotes.Ask",
            Class = "RemoteFunction",
            Purpose = "The server returns the same values, or nothing for wrong values. OnClientInvoke has the function Answer, and the server never calls it",
            Values = {
                Counter = "Ask",
                Callback = "Answer"
            }
        },
        {
            Id = "Pulse",
            Path = "ReplicatedStorage.Testbed.Remotes.Pulse",
            Class = "RemoteEvent",
            Purpose = "The server sends a text and the uptime to all players one time each second",
            Values = {
                ReceiveText = "finalUNC-pulse",
                SecondsBetween = 1,
                Counter = "Pulse"
            }
        },
        {
            Id = "ServerCounts",
            Path = "PlayerGui.Testbed",
            Class = "ScreenGui",
            Purpose = "The server makes it for each player and writes its counters here as attributes. Only you can see it",
            Properties = {
                Enabled = false,
                ResetOnSpawn = false
            },
            Values = {
                Counters = {"Echo", "Unreliable", "Ask", "Pulse", "Judge", "Session", "Dropped", "Touches", "ClickNearClicks", "ClickFarClicks", "PromptInstantTriggers", "PromptHoldTriggers", "PromptDisabledTriggers", "PromptFarTriggers", "Wheels", "WheelX", "WheelY"}
            },
            Runtime = true
        },
        {
            Id = "Wheel",
            Path = "PlayerGui.Testbed.Wheel",
            Class = "Frame",
            Purpose = "A Frame of the server for replicatesignal. MouseWheelForward with two numbers sets WheelX and WheelY of ServerCounts",
            Values = {
                Signal = "MouseWheelForward"
            },
            Runtime = true
        },
        {
            Id = "Vault",
            Path = "PlayerScripts.Testbed.Vault",
            Class = "LocalScript",
            Purpose = "Hides the values of this session in upvalues, tables, a stack, its environment and objects without a parent. It looks at the effects for the judge",
            Properties = {
                Enabled = true
            },
            Attributes = {
                Ran = true
            }
        },
        {
            Id = "Sealed",
            Path = "ReplicatedStorage.Testbed.Modules.Sealed",
            Class = "ModuleScript",
            Purpose = "The script Vault fills this table with its functions Upvalues, Call, Function, Constant, Upvalue and Outer, and with the tables Frozen and Locked"
        },
        {
            Id = "SealedFunction",
            Path = "ReplicatedStorage.Testbed.Objects.Sealed",
            Class = "BindableFunction",
            Purpose = "The callback writes a value of this session into the table that it gets. Invoke copies the table, so only a direct call shows the value"
        },
        {
            Id = "SealedSignal",
            Path = "ReplicatedStorage.Testbed.Objects.Signals.Sealed",
            Class = "BindableEvent",
            Purpose = "The connected function writes a value of this session into the table that it gets. Fire copies the table, so only a direct call shows the value",
            Values = {
                Connections = 1
            }
        },
        {
            Id = "Pair",
            Path = "ReplicatedStorage.Testbed.Objects.Signals.Pair",
            Class = "BindableEvent",
            Purpose = "Two private counters are connected. Fire always adds 1 to both",
            Values = {
                Connections = 2
            }
        },
        {
            Id = "Silent",
            Path = "ReplicatedStorage.Testbed.Objects.Silent",
            Class = "TextBox",
            Purpose = "A private counter is connected to ReturnPressedFromOnScreenKeyboard, which never fires here on its own"
        },
        {
            Id = "Witness",
            Path = "ReplicatedStorage.Testbed.Objects.Witness",
            Class = "BindableFunction",
            Purpose = "Invoke(Task) lets the script Vault look at the effect of a task and report it to the server. It returns nothing"
        },
        {
            Id = "Judge",
            Path = "ReplicatedStorage.Testbed.Remotes.Judge",
            Class = "RemoteFunction",
            Purpose = "The test asks the server here: Answer(Task, Value), Mark(Task), Seen(Task) and Count(Name)",
            Values = {
                Counter = "Judge"
            }
        },
        {
            Id = "Session",
            Path = "ReplicatedStorage.Testbed.Remotes.Session",
            Class = "RemoteFunction",
            Purpose = "Only for the scripts Vault and Worker. A second claim makes the values worthless",
            Values = {
                Counter = "Session"
            }
        },
        {
            Id = "Pages",
            Path = "PlayerGui.Testbed.Pages",
            Class = "Folder",
            Purpose = "Ten modules with the names 1 to 10. Each one has another word in its constants, and the server picks the order",
            Runtime = true
        }
    }
}