local ExecutorTypes = require("@finalUNC/ExecutorTypes")

export type Level = "Core" | "Strict"
export type Tier = "Standard" | "Extra" | "Security" | "Custom"
export type Switch = "Crash" | "Teleport" | "Prompt"

export type Category =
    "Actors"
    | "Cache"
    | "Closures"
    | "Compatibility"
    | "Console"
    | "Crypt"
    | "Custom"
    | "Debug"
    | "Drawing"
    | "Encoding"
    | "Environment"
    | "Filesystem"
    | "Input"
    | "Instances"
    | "Interface"
    | "Metatable"
    | "Miscellaneous"
    | "Network"
    | "RakNet"
    | "Reflection"
    | "Regex"
    | "Scripts"
    | "Security"
    | "Signals"
    | "Threads"
    | "Vulnerabilities"

export type Lane =
    "Actors"
    | "Drawing"
    | "FastFlags"
    | "Hooks"
    | "HttpGet"
    | "HttpPost"
    | "Input"
    | "Listener"
    | "PacketsReceived"
    | "PacketsSent"
    | "Properties"
    | "RakNet"
    | "Request"
    | "Simulation"
    | "Solo"
    | "Teleport"
    | "Testbed"
    | "WebSocket"

export type State = "Waiting" | "Running" | "Passed" | "Failed" | "Skipped" | "NotRun"
export type Status = "Waiting" | "Running" | "Working" | "Partial" | "Broken" | "Missing" | "Skipped"
export type Counts = { [Status]: number }

export type Case = {
    Name: string,
    Level: Level?,
    Expect: string,
    Fix: string,
    Run: (Test: Test) -> (),
    OptIn: Switch?,
    Timeout: number?,
}

-- Where an executor can have a function at all. Elsewhere it does not count when it is missing
export type Device = "Computer" | "Windows"

export type Definition = {
    Name: string,
    Category: Category,
    Tier: Tier,
    Purpose: string,
    Signature: string,
    Cases: { Case },
    Aliases: { string }?,
    Lane: Lane?,
    Timeout: number?,
    Ordered: boolean?,
    OptIn: Switch?,
    Virtual: boolean?,
    IsValue: boolean?,
    Blind: string?,
    Device: Device?,
}

export type Failure = {
    What: string,
    Expected: string,
    Got: string,
}

-- The kinds that Test:Type knows, and the type that it gives back for each of them. Any other name gives unknown.
export type Kinds = {
    boolean: boolean,
    buffer: buffer,
    CFrame: CFrame,
    Color3: Color3,
    EnumItem: EnumItem,
    ["function"]: ExecutorTypes.Function,
    Instance: Instance,
    number: number,
    RBXScriptConnection: RBXScriptConnection,
    RBXScriptSignal: RBXScriptSignal,
    string: string,
    table: ExecutorTypes.Table,
    thread: thread,
    UDim2: UDim2,
    userdata: any,
    Vector2: Vector2,
    Vector3: Vector3,
    [string]: unknown,
}

-- The classes that the checks make. Test:Make also takes the name of any other class, and then it gives an Instance.
export type Classes = {
    Actor: Actor,
    AnimationRigData: AnimationRigData,
    Attachment: Attachment,
    Beam: Beam,
    BinaryStringValue: BinaryStringValue,
    BindableEvent: BindableEvent,
    BindableFunction: BindableFunction,
    BlockMesh: BlockMesh,
    BoolValue: BoolValue,
    BrickColorValue: BrickColorValue,
    CFrameValue: CFrameValue,
    ClickDetector: ClickDetector,
    Color3Value: Color3Value,
    Decal: Decal,
    Fire: Fire,
    Folder: Folder,
    Frame: Frame,
    Humanoid: Humanoid,
    ImageLabel: ImageLabel,
    IntValue: IntValue,
    LocalScript: LocalScript,
    Model: Model,
    ModuleScript: ModuleScript,
    NumberValue: NumberValue,
    ObjectValue: ObjectValue,
    Part: Part,
    ParticleEmitter: ParticleEmitter,
    PointLight: PointLight,
    ProximityPrompt: ProximityPrompt,
    RemoteFunction: RemoteFunction,
    ScreenGui: ScreenGui,
    Smoke: Smoke,
    Sound: Sound,
    StringValue: StringValue,
    SurfaceAppearance: SurfaceAppearance,
    TextBox: TextBox,
    TextButton: TextButton,
    TextLabel: TextLabel,
    Trail: Trail,
    UICorner: UICorner,
    Vector3Value: Vector3Value,
    ViewportFrame: ViewportFrame,
    [string]: Instance,
}

-- The Test object without the function under test.
-- Name, Want and ClassName have the type K | "", because the checker keeps the exact text of a literal only in a union
-- with another literal. The result then has the type of this function, this kind or this class.
export type TestBase = {
    TargetName: string,
    Definition: Definition,
    Case: Case,
    Notes: { string },
    Undo: { () -> () },
    Asserts: number,
    Steps: { string },
    LastStep: string?,
    Closed: boolean,
    Began: number?,
    Failure: Failure?,
    SkipReason: string?,
    NeedsLobby: boolean?,
    Uses: { [string]: boolean },

    read Describe: (Value: unknown) -> string,
    read IsTemporary: (Path: string) -> boolean,
    read CanRemove: (Name: string) -> boolean,
    read Clear: (Path: string) -> (),

    read Equal: <T>(self: TestBase, Got: T, Want: unknown, What: string) -> T,
    read Differs: <T>(self: TestBase, Got: T, Other: unknown, What: string) -> T,
    read True: (self: TestBase, Got: unknown, What: string) -> (),
    read False: (self: TestBase, Got: unknown, What: string) -> (),
    read Type: <K>(self: TestBase, Got: unknown, Want: K | "", What: string) -> index<Kinds, K>,
    read OneOf: <T>(self: TestBase, Got: T, Allowed: { any }, What: string) -> T,
    read Near: (self: TestBase, Got: unknown, Want: number, Tolerance: number, What: string) -> number,
    read Same: <T>(self: TestBase, Got: T, Want: unknown, What: string) -> T,
    read Contains: (self: TestBase, List: unknown, Value: unknown, What: string) -> any,
    read Lacks: (self: TestBase, List: unknown, Value: unknown, What: string) -> (),
    read Rejects: (self: TestBase, What: string, Action: ExecutorTypes.Function, ...any) -> any,
    read Runs: <R...>(self: TestBase, What: string, Action: (...any) -> R..., ...any) -> R...,
    read GivesNone: (self: TestBase, What: string, Action: ExecutorTypes.Function, ...any) -> (),
    read Try: (self: TestBase, Action: ExecutorTypes.Function, ...any) -> (boolean, ...any),
    read Fail: (self: TestBase, What: string, Expected: string, Got: string) -> never,

    read Need: <K>(self: TestBase, Name: K | "") -> index<ExecutorTypes.Functions, K>,
    read Find: <K>(self: TestBase, Name: K | "") -> index<ExecutorTypes.Functions, K>?,
    read Has: (self: TestBase, Path: string) -> any,
    read Skip: (self: TestBase, Reason: string) -> never,
    read Unproven: (self: TestBase, Reason: string) -> never,
    read Note: (self: TestBase, Text: string) -> (),

    read Defer: (self: TestBase, Action: () -> ()) -> (),
    read Connect: <A...>(
        self: TestBase,
        Signal: RBXScriptSignal<A...>,
        Listener: (A...) -> ()
    ) -> RBXScriptConnection,
    read Make: <K>(
        self: TestBase,
        ClassName: K | "",
        Properties: { [string]: any }?
    ) -> index<Classes, K>,
    read Path: (self: TestBase, Extension: string?) -> string,
    read Random: (self: TestBase, Length: number?) -> string,
    read Until: (self: TestBase, Condition: () -> unknown, Seconds: number?) -> boolean,
    read Release: (self: TestBase) -> { string },
}

export type Test = TestBase & {
    Target: any,
}

export type TestOf<Name> = TestBase & {
    Target: ExecutorTypes.Of<Name>,
}

export type CaseResult = {
    Name: string,
    Level: Level,
    Expect: string,
    Fix: string,
    State: State,
    Notes: { string },
    Seconds: number,
    What: string?,
    Expected: string?,
    Got: string?,
    Error: string?,
    Stack: string?,
    Steps: { string }?,
    Reason: string?,
    NeedsLobby: boolean?,
    IsLeftOut: boolean?,
    Uses: { [string]: boolean }?,
}

export type Record = {
    Name: string,
    Category: Category,
    Tier: Tier,
    Purpose: string,
    Signature: string,
    Blind: string?,
    Status: Status,
    Cases: { CaseResult },
    Passed: number,
    Failed: number,
    Skipped: number,
    Credit: number,
    Seconds: number,
    FoundAs: string?,
    Reason: string?,
    NeverReturns: boolean?,
    Causes: { string }?,
}

export type Job = {
    Definition: Definition,
    Record: Record,
}

-- What a new run from the menu of the window tests.
export type Choice = "Standard" | "All" | "Everything"

export type Options = {
    Standard: boolean,
    Lenient: boolean,
    All: boolean,
    Only: { string },
    Skip: { string },
    Custom: { [unknown]: unknown },
    Debug: boolean,
    Crash: boolean,
    Prompt: boolean,
    Teleport: boolean,
    Seed: number,
    Save: boolean,
    Window: boolean,
    Invite: boolean,
}

export type Info = {
    Version: string,
    Executor: string,
    ExecutorVersion: string,
    Roblox: string,
    Date: string,
    Seed: number,
}

export type Summary = {
    Score: number,
    LenientScore: number,
    SecurityScore: number,
    IsLenient: boolean,
    HasScore: boolean,
    HasSecurity: boolean,
    Protections: number,
    ProtectionsTested: number,
    ExtrasFound: number,
    ExtrasWorking: number,
    Unproven: number,
    Problem: string?,
    Counts: Counts,
    ChecksPassed: number,
    ChecksRun: number,
    Functions: number,
    Seconds: number,
}

return {}
