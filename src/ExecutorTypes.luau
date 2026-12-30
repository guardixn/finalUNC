export type Function = (...any) -> ...any
export type Table = { [any]: any }

-- A function, a level of the stack, or a thread with a level after it.
export type DebugInfo = (Target: Function | number | thread, ...string | number) -> ...any

export type SignalConnection = {
    Disconnect: (self: SignalConnection) -> (),
}

export type Signal<T... = ...any> = {
    Connect: (self: Signal<T...>, Action: (T...) -> ()) -> SignalConnection,
    Once: (self: Signal<T...>, Action: (T...) -> ()) -> SignalConnection,
    Wait: (self: Signal<T...>) -> T...,
    Fire: (self: Signal<T...>, T...) -> (),
}

export type Connection = {
    Enabled: boolean,
    ForeignState: boolean,
    LuaConnection: boolean,
    Function: Function?,
    Thread: thread?,
    Fire: (self: Connection, ...any) -> (),
    Defer: (self: Connection, ...any) -> (),
    Disable: (self: Connection) -> (),
    Enable: (self: Connection) -> (),
    Disconnect: (self: Connection) -> (),
}

export type CommChannel = {
    Event: Signal,
    Fire: (self: CommChannel, ...any) -> (),
}

export type LuaStateProxy = {
    Id: number,
    IsActorState: boolean,
    Event: Signal,
    GetActors: (self: LuaStateProxy) -> { Actor },
    Execute: (self: LuaStateProxy, Source: string, ...any) -> (),
}

export type AllFilter = {
    Filters: { Filter },
}

export type AnyFilter = {
    Filters: { Filter },
}

export type ArgCountFilter = {
    ArgumentCount: number,
}

export type ArgumentFilter = {
    ArgumentIndex: number,
    Argument: any,
    StripNull: boolean,
}

export type CallerFilter = {
    Invert: boolean,
}

export type InstanceTypeFilter = {
    ArgumentIndex: number,
    InstanceType: string,
}

export type NamecallFilter = {
    NamecallMethod: string,
}

export type NotFilter = {
    Target: Filter,
}

export type TypeFilter = {
    ArgumentIndex: number,
    ArgumentType: string,
}

export type UserdataTypeFilter = {
    ArgumentIndex: number,
    UserdataType: unknown,
}

export type Filter =
    AllFilter
    | AnyFilter
    | ArgCountFilter
    | ArgumentFilter
    | CallerFilter
    | InstanceTypeFilter
    | NamecallFilter
    | NotFilter
    | TypeFilter
    | UserdataTypeFilter

export type ProtoProxy = unknown

export type FunctionInfo = {
    func: Function,
    what: string,
    name: string,
    source: string,
    short_src: string,
    currentline: number,
    nups: number,
    numparams: number,
    is_vararg: number | boolean,
}

export type Drawing = {
    Visible: boolean,
    ZIndex: number,
    Transparency: number,
    Color: Color3,
    Destroy: (self: Drawing) -> (),
    Remove: (self: Drawing) -> (),
    [string]: any,
}

export type DrawFont = {
    GetTextBounds: (self: DrawFont, Size: number, Text: string) -> Vector2,
}

export type DrawFontOptions = {
    PixelSize: number,
    Glyphs: { { number } }?,
}

export type DirectoryWatcher = {
    OnChanged: Signal,
    OnCreated: Signal?,
    OnDeleted: Signal?,
    OnRenamed: Signal?,
    OnOverflow: Signal?,
    Path: string?,
    Recursive: boolean?,
    Destroy: ((self: DirectoryWatcher) -> ())?,
}

export type MessageBoxOptions = {
    Title: string?,
    Text: string?,
    Icon: any?,
    Buttons: { string }?,
    Duration: number?,
    Yield: boolean?,
    Callback: ((Choice: string) -> ())?,
}

export type MessageBox = {
    Show: (self: MessageBox) -> (),
    Close: (self: MessageBox) -> (),
    OnChoice: (self: MessageBox, Callback: (Choice: string) -> ()) -> (),
}

export type Request = {
    Url: string,
    Method: string?,
    Headers: { [string]: string }?,
    Body: string?,
    Cookies: { [string]: string }?,
}

export type Response = {
    Success: boolean,
    StatusCode: number,
    StatusMessage: string,
    Headers: { [string]: string },
    Body: string,
}

export type WebSocket = {
    Send: (self: WebSocket, Message: string, IsBinary: boolean?) -> (),
    Close: (self: WebSocket) -> (),
    OnMessage: Signal<string>,
    OnClose: Signal<...any>,
}

export type JsonOptions = {
    pretty: boolean?,
    sortKeys: boolean?,
    useNull: boolean?,
    maxDepth: number?,
}

export type FileDialogOptions = {
    title: string?,
    defaultPath: string?,
    extensionFilter: any?,
}

export type RakNetPacket = {
    AsString: string,
    AsBuffer: buffer,
    AsArray: { number },
    Size: number,
    PacketId: number,
    Priority: number,
    Reliability: number,
    OrderingChannel: number,
    SetData: (self: RakNetPacket, Data: buffer | string | { number }) -> (),
    Block: (self: RakNetPacket) -> (),
}

export type Regex = {
    Match: (self: Regex, Text: string) -> ...any,
    MatchMany: (self: Regex, Text: string) -> { any },
    Replace: (self: Regex, Text: string, New: string) -> string,
}

export type DecompilerFormatter = {
    IndentWidth: number,
    ColumnLimit: number,
    AppendSemicolons: boolean,
    EmitParameterTypes: boolean,
}

export type DisassemblerOptions = {
    Recursive: boolean?,
    ShowLines: boolean?,
    ShowConstants: boolean?,
    StringPreviewMax: number?,
}

export type DecompilerOptions = {
    SmartVariableRenamer: boolean,
    FunctionDeclarations: boolean,
    ConstantFolding: boolean,
    ConditionSimplifier: boolean,
    Inliner: boolean,
    RecoverInlinedCalls: boolean,
    TypeInference: boolean,
    StringInterpolation: boolean,
    KnownConstants: boolean,
    Formatter: DecompilerFormatter,
}

export type SaveInstanceOptions = {
    FilePath: string,
    IgnoreArchivable: boolean,
    SavePlayerCharacters: boolean,
    SavePlayers: boolean,
    DisableCompression: boolean,
    DecompileScripts: boolean,
    SaveNonCreatable: boolean,
    SaveNilInstances: boolean,
    CopyToClipboard: boolean,
    IgnoreList: { Instance },
    DecompilerOptions: DecompilerOptions,
}

export type Functions = {
    createcommchannel: () -> (number | string, CommChannel),
    getactorfromthread: (Target: thread) -> Actor?,
    getactors: () -> { Actor },
    getactorstates: () -> { LuaStateProxy },
    getactorthreads: () -> { thread },
    getcommchannel: (Id: number | string) -> CommChannel?,
    getcurrentactor: () -> Actor?,
    getdeletedactors: () -> { Actor | thread },
    getgamestate: () -> LuaStateProxy?,
    getluastate: (Target: (Actor | LuaSourceContainer)?) -> LuaStateProxy?,
    isparallel: () -> boolean,
    ["LuaStateProxy.new"]: () -> LuaStateProxy?,
    on_actor_added: BindableEvent,
    on_actor_state_created: Signal<Actor>,
    runonactor: (Target: Actor, Source: string, ...any) -> (),
    ["cache.invalidate"]: (Object: Instance) -> (),
    ["cache.iscached"]: (Object: Instance) -> boolean,
    ["cache.replace"]: (Object: Instance, NewObject: Instance) -> (),
    getinstancecache: () -> { [any]: Instance },
    ["AllFilter.new"]: (Filters: { Filter }?) -> AllFilter,
    ["AnyFilter.new"]: (Filters: { Filter }?) -> AnyFilter,
    ["ArgCountFilter.new"]: (Count: number) -> ArgCountFilter,
    ["ArgumentFilter.new"]: (Index: number, Value: any) -> ArgumentFilter,
    ["CallerFilter.new"]: (Invert: boolean?) -> CallerFilter,
    checkcaller: () -> boolean,
    clonefunction: <A..., R...>(Target: (A...) -> R...) -> (A...) -> R...,
    comparefunctions: (First: Function, Second: Function) -> boolean,
    getfilter: (Filter: Filter, Original: Function, Hook: Function) -> Function,
    getfunctionbytecode: (Target: Function) -> string,
    getfunctionhash: (Target: Function) -> string,
    getfunctionreferences: (Target: Function) -> { any },
    getobjectreferences: (Object: any) -> { any },
    hookfunction: <A1..., R1..., A2..., R2...>(
        Target: (A1...) -> R1...,
        Hook: (A2...) -> R2...,
        Filter: Filter?
    ) -> (A1...) -> R1...,
    hookmetamethod: (
        Object: Table | Instance | unknown,
        Metamethod: string,
        Hook: Function,
        ArgumentGuard: boolean?,
        Filter: Filter?
    ) -> Function,
    hookproto: (Proto: ProtoProxy | Function, Hook: Function) -> (),
    ["InstanceTypeFilter.new"]: (Index: number, ClassName: string) -> InstanceTypeFilter,
    iscclosure: (Target: Function) -> boolean,
    isexecutorclosure: (Target: Function) -> boolean,
    isfunctionhooked: (Target: Function) -> boolean,
    islclosure: (Target: Function) -> boolean,
    isnewcclosure: (Target: Function) -> boolean,
    isprotohooked: (Proto: ProtoProxy | Function) -> boolean,
    isstackhidden: (Target: Function | number) -> boolean,
    isunhookable: (Target: Function) -> boolean,
    loadstring: (Source: string, ChunkName: string?) -> (Function?, string?),
    makeunhookable: (Target: Function) -> (),
    ["NamecallFilter.new"]: (Method: string) -> NamecallFilter,
    newcclosure: <A..., R...>(Target: (A...) -> R..., Name: string?) -> (A...) -> R...,
    newlclosure: <A..., R...>(Target: (A...) -> R..., Name: string?) -> (A...) -> R...,
    ["NotFilter.new"]: (Target: Filter) -> NotFilter,
    restorefunction: (Target: Function) -> (),
    restoreproto: (Proto: ProtoProxy | Function) -> (),
    setstackhidden: (Target: Function | number, Hidden: boolean) -> (),
    trampoline_call: (
        Target: Function,
        CallStack: { { func: Function, currentline: number } },
        ThreadOptions: { script: Instance?, identity: number?, env: Table?, thread: thread? },
        ...any
    ) -> (boolean, ...any),
    ["TypeFilter.new"]: (Index: number, Type: string) -> TypeFilter,
    ["UserdataTypeFilter.new"]: (Index: number, Example: unknown) -> UserdataTypeFilter,
    wrapclosure: <A..., R...>(Target: (A...) -> R...) -> (A...) -> R...,
    printconsole: (Text: string, Red: number?, Green: number?, Blue: number?) -> (),
    rconsoleclear: () -> (),
    rconsolecreate: () -> (),
    rconsoledestroy: () -> (),
    rconsoleerr: (Text: string) -> (),
    rconsolehidden: () -> boolean,
    rconsolehide: () -> (),
    rconsoleinfo: (Text: string) -> (),
    rconsoleinput: () -> string,
    rconsoleprint: (Text: string) -> (),
    rconsolesettitle: (Title: string) -> (),
    rconsoletoggle: () -> (),
    rconsoletop: (OnTop: boolean) -> (),
    rconsolewarn: (Text: string) -> (),
    ["crypt.decrypt"]: (Data: string, Key: string, IV: string, Mode: string?) -> string,
    ["crypt.encrypt"]: (Data: string, Key: string, IV: string?, Mode: string?) -> (string, string),
    ["crypt.generatebytes"]: (Size: number) -> string,
    ["crypt.generatekey"]: () -> string,
    ["crypt.hash"]: (Data: string, Algorithm: string) -> string,
    ["crypt.hmac"]: (Key: string, Data: string, Algorithm: string) -> string,
    ["crypt.random"]: (Length: number) -> string,
    ["debug.getcallstack"]: (Thread: thread?) -> { { func: Function, currentline: number?, line: number? } },
    ["debug.getconstant"]: (Target: Function | number, Index: number) -> any,
    ["debug.getconstants"]: (Target: Function | number) -> { [number]: any },
    ["debug.getinfo"]: (Target: Function | number, Fields: string?) -> FunctionInfo,
    ["debug.getproto"]: (Target: Function | number, Index: number, Activated: boolean?) -> any,
    ["debug.getprotos"]: (Target: Function | number) -> { any },
    ["debug.getsafeenv"]: (Target: Table | Function | thread) -> boolean,
    ["debug.getstack"]: ((Level: number, Index: number?) -> any)
        & ((Thread: thread, Level: number, Index: number?) -> any),
    ["debug.getupvalue"]: (Target: Function | number, Index: number) -> any,
    ["debug.getupvalues"]: (Target: Function | number) -> { [number]: any },
    ["debug.info"]: DebugInfo,
    ["debug.isvalidlevel"]: (Level: number, Thread: thread?) -> boolean,
    ["debug.setconstant"]: (Target: Function | number, Index: number, Value: any) -> (),
    ["debug.setinfo"]: (Target: Function, Info: { [string]: any }) -> (),
    ["debug.setname"]: (Target: Function, Name: string) -> (),
    ["debug.setproto"]: (Target: Function | number, Index: number, New: Function) -> (),
    ["debug.setsafeenv"]: (Target: Table | Function | thread, Enabled: boolean) -> (),
    ["debug.setstack"]: ((Level: number, Index: number, Value: any) -> ())
        & ((Thread: thread, Level: number, Index: number, Value: any) -> ()),
    ["debug.setupvalue"]: (Target: Function | number, Index: number, Value: any) -> (),
    getreg: () -> Table,
    cleardrawcache: () -> (),
    ["DrawFont.Register"]: (Data: string, Options: DrawFontOptions) -> DrawFont?,
    ["Drawing.Fonts"]: { [string]: number },
    ["Drawing.new"]: (Type: string) -> Drawing,
    ["DrawingImmediate.GetPaint"]: (ZIndex: number?) -> RBXScriptSignal,
    getrenderproperty: (Object: Drawing, Property: string) -> any,
    isrenderobj: (Object: any) -> boolean,
    setrenderproperty: (Object: Drawing, Property: string, Value: any) -> (),
    base64decode: (Data: string) -> string,
    base64encode: (Data: string) -> string,
    ["json.decode"]: (Text: string, Options: JsonOptions?) -> any,
    ["json.decodeSafe"]: (Text: string, Options: JsonOptions?) -> (boolean, any, string?, number?),
    ["json.encode"]: (Value: any, Options: JsonOptions?) -> string,
    ["json.validate"]: (Text: string, Options: JsonOptions?) -> (boolean, string?, number?),
    lz4compress: (Data: string) -> string,
    lz4decompress: (Data: string, Size: number?) -> string,
    zstdcompress: (Data: string, Level: number?) -> string,
    zstddecompress: (Data: string) -> string,
    filtergc: (FilterType: "function" | "table", Options: { [string]: any }, ReturnOne: boolean?) -> any,
    getgc: (IncludeTables: boolean?) -> { any },
    getgenv: () -> Table,
    getmenv: (Module: ModuleScript) -> Table?,
    getoriginalenv: (Target: any?) -> Table,
    getrenv: () -> Table,
    getscriptglobals: () -> { _G: any, shared: any },
    getsenv: (Script: LocalScript | ModuleScript | Script) -> Table?,
    gettenv: (Thread: thread?) -> Table?,
    appendfile: (Path: string, Data: string) -> (),
    appendfileasync: (Path: string, Data: string) -> (),
    delfile: (Path: string) -> (),
    delfolder: (Path: string) -> (),
    ["DirectoryWatcher.new"]: (Path: string, Recursive: boolean?) -> DirectoryWatcher,
    dofile: (Path: string) -> (),
    getcustomasset: (Path: string) -> string,
    getfilesize: (Path: string) -> number,
    isfile: (Path: string) -> boolean,
    isfolder: (Path: string) -> boolean,
    listfiles: (Path: string) -> { string },
    loadfile: (Path: string, ChunkName: string?) -> (Function?, string?),
    loadfileasync: (Path: string) -> (Function?, string?),
    makefolder: (Path: string) -> (),
    movefile: (Path: string, NewPath: string) -> (),
    openfiledialog: (Options: FileDialogOptions?) -> any?,
    openfilesdialog: (Options: FileDialogOptions?) -> { any }?,
    openfolderdialog: (Options: FileDialogOptions?) -> any?,
    readfile: (Path: string) -> string,
    readfileasync: (Path: string) -> string,
    renamefile: (Path: string, NewPath: string) -> (),
    savefiledialog: (Options: FileDialogOptions?) -> any?,
    writecustomasset: (Path: string, Data: string) -> string,
    writefile: (Path: string, Data: string) -> (),
    writefileasync: (Path: string, Data: string) -> (),
    iskeydown: (KeyCode: number) -> boolean,
    iskeytoggled: (KeyCode: number) -> boolean,
    isrbxactive: () -> boolean,
    keyclick: (KeyCode: number) -> (),
    keypress: (KeyCode: number) -> (),
    keyrelease: (KeyCode: number) -> (),
    mouse1click: () -> (),
    mouse1press: () -> (),
    mouse1release: () -> (),
    mouse2click: () -> (),
    mouse2press: () -> (),
    mouse2release: () -> (),
    mousemoveabs: (X: number, Y: number) -> (),
    mousemoverel: (X: number, Y: number) -> (),
    mousescroll: (Delta: number) -> (),
    cloneref: <T>(Object: T & Instance) -> T,
    compareinstances: (First: Instance, Second: Instance) -> boolean,
    fireclickdetector: (Detector: ClickDetector, Distance: number?, Event: string?) -> (),
    fireproximityprompt: (Prompt: ProximityPrompt) -> (),
    firetouchinterest: (Toucher: BasePart, Target: BasePart, Toggle: boolean | number) -> (),
    getcallbackthread: (Object: Instance, Property: string) -> thread?,
    getcallbackvalue: (Object: Instance, Property: string) -> Function?,
    gethui: () -> BasePlayerGui | Folder,
    getinstances: () -> { Instance },
    getnilinstances: () -> { Instance },
    getproximitypromptduration: (Prompt: ProximityPrompt) -> number,
    getrendersteppedlist: () -> { { Name: string, Priority: number, Function: ((number) -> ())?, Thread: thread? } },
    getsimulationradius: () -> number,
    isnetworkowner: (Part: BasePart) -> boolean,
    setproximitypromptduration: (Prompt: ProximityPrompt, Duration: number) -> (),
    setsimulationradius: (Radius: number, MaxRadius: number?) -> (),
    messagebox: (Text: string, Caption: string, Flags: number) -> number,
    ["MessageBox.new"]: (Options: MessageBoxOptions) -> MessageBox,
    getmetafield: (Target: any, Field: string) -> any,
    getnamecallmethod: () -> string?,
    getrawmetatable: (Object: any) -> Table?,
    hasmetafield: (Target: any, Field: string) -> boolean,
    hasmetatable: (Target: any) -> boolean,
    isprotected: (Table: Table) -> boolean,
    isreadonly: (Table: Table) -> boolean,
    iswritable: (Table: Table) -> boolean,
    makereadonly: (Table: Table) -> (),
    makewritable: (Table: Table) -> (),
    setnamecallmethod: (Method: string) -> (),
    setrawmetatable: <T>(Object: T, Metatable: Table) -> T,
    setreadonly: (Table: Table, State: boolean) -> (),
    bit: { [string]: (...number) -> number },
    debug: { [string]: any },
    clearqueueonteleport: () -> (),
    get_process_identifier: () -> number,
    getclipboard: () -> string?,
    getfflag: (Name: string) -> string,
    getfflagtype: (Name: string) -> string,
    getfpscap: () -> number,
    gethwid: () -> string,
    getteleportqueue: () -> { string },
    identifyexecutor: () -> (string, string),
    queueonteleport: (Code: string) -> (),
    setclipboard: (Text: string) -> (),
    setfflag: (Name: string, Value: string | number | boolean) -> boolean?,
    setfpscap: (Fps: number) -> (),
    setrbxclipboard: (Data: string) -> (),
    ["game.HttpGet"]: (self: DataModel, Url: string, NoCache: boolean?) -> string,
    ["game.HttpPost"]: (self: DataModel, Url: string, Data: string, ContentType: string?) -> string,
    httpget: (Url: string) -> string,
    httppost: (Url: string, Data: string, ContentType: string?) -> string,
    request: (Options: Request) -> Response,
    ["WebSocket.connect"]: (Url: string) -> WebSocket,
    ["raknet.addreceivehook"]: (Callback: (Packet: RakNetPacket) -> ()) -> (),
    ["raknet.addsendhook"]: (Callback: (Packet: RakNetPacket) -> ()) -> (),
    ["raknet.is_enabled"]: () -> boolean,
    ["RakNet.OnPacketReceive"]: Signal<RakNetPacket>,
    ["RakNet.OnPacketSend"]: Signal<RakNetPacket>,
    ["raknet.receive"]: (Data: buffer | string) -> (),
    ["raknet.removereceivehook"]: (Callback: (Packet: RakNetPacket) -> ()) -> (),
    ["raknet.removesendhook"]: (Callback: (Packet: RakNetPacket) -> ()) -> (),
    ["raknet.send"]: (
        Data: buffer | string | { number },
        Priority: number?,
        Reliability: number?,
        OrderingChannel: number?
    ) -> (),
    getbspval: (Object: Instance, Property: string, AsBase64: boolean?) -> string,
    gethiddenproperties: (Object: Object) -> { [string]: any },
    gethiddenproperty: (Object: Object, Property: string) -> (any, boolean),
    getproperties: (Object: Object) -> { [string]: any },
    getthreadidentity: () -> number,
    isscriptable: (Object: Object, Property: string) -> boolean?,
    sethiddenproperty: (Object: Object, Property: string, Value: any) -> boolean,
    setscriptable: (Object: Object, Property: string, State: boolean) -> boolean?,
    setthreadidentity: (Identity: number) -> (),
    ["Regex.Escape"]: (Text: string) -> string,
    ["Regex.new"]: (Pattern: string) -> Regex,
    decompile: (Script: LuaSourceContainer, Options: DecompilerOptions?) -> string,
    ["DecompilerFormatter.new"]: () -> DecompilerFormatter,
    ["DecompilerOptions.new"]: () -> DecompilerOptions,
    disassemble: (Function: Function, Options: DisassemblerOptions?) -> string,
    ["game.GetObjects"]: (self: DataModel, Asset: string) -> { Instance },
    getcallingscript: () -> (BaseScript | ModuleScript)?,
    getloadedmodules: () -> { ModuleScript },
    getmodules: () -> { ModuleScript },
    getrunningscripts: () -> { BaseScript | ModuleScript },
    getscriptbytecode: (Script: BaseScript | ModuleScript) -> string?,
    getscriptclosure: (Script: BaseScript | ModuleScript) -> Function?,
    getscriptfromthread: (Thread: thread) -> (BaseScript | ModuleScript)?,
    getscripthash: (Script: BaseScript | ModuleScript) -> string?,
    getscripts: () -> { BaseScript | ModuleScript },
    getscriptthread: (Script: BaseScript | ModuleScript) -> thread?,
    iscorescript: (Script: LuaSourceContainer) -> boolean,
    ismoduleloaded: (Module: ModuleScript) -> boolean,
    require: (Module: ModuleScript) -> any,
    saveinstance: (Root: Instance, Options: SaveInstanceOptions | { [string]: any } | nil) -> string?,
    ["SaveInstanceOptions.new"]: () -> SaveInstanceOptions,
    saveplace: (Options: SaveInstanceOptions | { [string]: any } | nil) -> (),
    cansignalreplicate: (Signal: RBXScriptSignal) -> boolean,
    cfiresignal: (Signal: RBXScriptSignal, ...any) -> (),
    defersignal: (Signal: RBXScriptSignal, ...any) -> (),
    disableconnection: (Connection: Connection) -> (),
    enableconnection: (Connection: Connection) -> (),
    firesignal: (Signal: RBXScriptSignal, ...any) -> (),
    getallreplicatesignals: () -> { RBXScriptSignal },
    getconnection: (Signal: RBXScriptSignal, Index: number) -> Connection?,
    getconnectionfunction: (Connection: Connection, ReturnRaw: boolean?) -> any,
    getconnections: (Signal: RBXScriptSignal) -> { Connection },
    getconnectionthread: (Connection: Connection) -> thread,
    geteventmember: (Object: Instance, EventName: string) -> RBXScriptSignal,
    getsignalarguments: (Signal: RBXScriptSignal) -> { string },
    getsignalargumentsinfo: (Signal: RBXScriptSignal) -> { { Name: string, Type: string } },
    getsignalwhitelist: () -> { { Parent: string, Event: string } },
    hooksignal: (
        Signal: RBXScriptSignal,
        Hook: (Info: { Connection: Connection, Function: any, Index: number? }, ...any) -> boolean
    ) -> (),
    isconnectionenabled: (Connection: Connection) -> boolean,
    isgamescriptconnection: (Connection: Connection) -> boolean,
    isluaconnection: (Connection: Connection) -> boolean,
    issignalhooked: (Signal: RBXScriptSignal) -> boolean,
    iswaitingconnection: (Connection: Connection) -> boolean,
    replicatesignal: (Signal: RBXScriptSignal, ...any) -> (),
    restoresignal: (Signal: RBXScriptSignal) -> (),
    setconnectionenabled: (Connection: Connection, Enable: boolean) -> (),
    ["Signal.new"]: () -> Signal,
    getallthreads: () -> { thread },
    isexecutorthread: (Thread: thread?) -> boolean,
    ["oth.get_original_thread"]: () -> thread?,
    ["oth.get_root_callback"]: (Target: Function?) -> Function?,
    ["oth.hook"]: (Target: Function, Hook: Function, Filter: Filter?) -> Function,
    ["oth.is_hook_thread"]: () -> boolean,
    ["oth.is_hooked"]: (Target: Function) -> boolean,
    ["oth.unhook"]: (Target: Function, HookOrOriginal: Function?) -> boolean,
    runonthread: (Thread: thread | LuaStateProxy | unknown, Source: string, ...any) -> (),
    setfenv: (Target: Function | number, Environment: Table) -> Function,
    ["syn.unprotect_gui"]: (Object: Instance) -> (),
    ["json.unescape"]: (Text: string) -> string,
    ["json.escape"]: (Text: string) -> string,
    ["json.quote"]: (Text: string) -> string,
    ["json.array"]: (List: { any }?) -> { any },
    ["json.object"]: (Fields: Table?) -> Table,
    ["json.encodePretty"]: (Value: any, Options: JsonOptions?) -> string,
}

export type Name = keyof<Functions>
export type Of<Name> = index<Functions, Name>

return {}
