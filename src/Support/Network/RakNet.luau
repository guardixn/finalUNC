local Env = require("@finalUNC/Shared/Env")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local PacketRecorder = require("@finalUNC/Support/Network/PacketRecorder")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.Test
type Direction = PacketRecorder.Direction
type Source = PacketRecorder.Source
type Recorder = PacketRecorder.Recorder
type Turn = { Start: number, End: number }

export type Observation = {
    Recorders: { [Direction]: Recorder },
    IsUnanswered: boolean,
}

local RakNet = {}

local MarkLength: number = 480
local CallsPerTurn: number = 3
local MostTurns: number = 12
local LoudTurns: number = 10
local Marked: string = "a remote that may carry test data, and only such data proves that a packet is real"
local IsHookQuiet: boolean = false

function RakNet.SourceOf(Test: Test): Source
    for _, Names: PacketRecorder.Names in PacketRecorder.Directions do
        if Test.Definition.Name == Names.Signals[1] then
            return "Signal"
        end
    end

    return "Hook"
end

local function IsEnabled(): boolean?
    local Flag: any = Env.Find("raknet.is_enabled")

    if type(Flag) == "function" then
        local Success: boolean, Value: any = pcall(Flag)

        Flag = Success and Value
    end

    if type(Flag) ~= "boolean" then
        return nil
    end

    return Flag
end

local function CountOneTime(Test: Test): ()
    for _, Names: PacketRecorder.Names in PacketRecorder.Directions do
        if not table.find({ Names.Signals[1], Names.Add, Names.Remove }, Test.Definition.Name) then
            continue
        end

        local Found: string = table.find(Names.Signals, Test.TargetName) and "Signal" or "Hook"

        if Found ~= RakNet.SourceOf(Test) then
            local Other: string = Found == "Signal" and Names.Signals[1] or Names.Add

            Test:Skip(`this executor has {Test.TargetName} for these packets. It counts one time, under {Other}`)
        end
    end
end

function RakNet.Require(Test: Test): ()
    CountOneTime(Test)

    if game:GetService("RunService"):IsStudio() then
        Test:Skip("Roblox Studio has no network connection that a packet hook can see")
    end

    if IsEnabled() == false then
        Test:Skip("the packet library is off. Turn it on in the settings of the executor")
    end
end

function RakNet.IsReady(Recorder: Recorder): boolean
    if Recorder.Count < 3 then
        return false
    end

    local First = Recorder.Samples[1]

    for _, v: PacketRecorder.Sample in Recorder.Samples do
        if type(v.Bytes) ~= "string" or v.Bytes ~= First.Bytes or v.Packed ~= First.Packed then
            return true
        end
    end

    return false
end

local function IsSettled(Recorder: Recorder): boolean
    return Recorder.Missing ~= nil or Recorder.Problem ~= nil or RakNet.IsReady(Recorder)
end

local function NewMark(): string
    local Letters: { string } = {}

    for Position = 1, MarkLength do
        Letters[Position] = string.char(Values.RandomNumber(0, 255))
    end

    return table.concat(Letters)
end

local function BytesBetween(Recorder: Recorder, First: number, Last: number): number
    local Sum: number = 0

    for _, v: { Time: number, Size: number } in Recorder.Sizes do
        Sum += v.Time >= First and v.Time < Last and v.Size or 0
    end

    return Sum
end

local function IsLouder(Recorder: Recorder, Turns: { Turn }): boolean
    local Loud: number = 0

    for _, v: Turn in Turns do
        local Before: number = BytesBetween(Recorder, 2 * v.Start - v.End, v.Start)
        local During: number = BytesBetween(Recorder, v.Start, v.End)

        Loud += During - Before >= MarkLength * CallsPerTurn / 2 and 1 or 0
    end

    return Loud >= LoudTurns
end

local function IsDecided(Recorder: Recorder): boolean
    return Recorder.Missing ~= nil or Recorder.Problem ~= nil or Recorder.Count == 0 or Recorder.HasMark == true
end

local function RunTurn(Test: Test, Remote: RemoteFunction, Mark: string): Turn?
    local Start: number, Answers: number = os.clock(), 0

    for _ = 1, CallsPerTurn do
        task.spawn(function(): ()
            Remote:InvokeServer(Mark)
            Answers += 1
        end)
    end

    local IsAnswered: boolean = Test:Until(function(): boolean
        return Answers == CallsPerTurn
    end, 1.5)

    task.wait()

    return IsAnswered and {
        Start = Start,
        End = os.clock(),
    } or nil
end

local function AskServer(Test: Test, All: Observation): ()
    local Remote = Lobby.NeedFixture(Test, "Shared", "Remotes.Ask", "a server that returns test data")
    local Send, Receive, Turns: { Turn } = All.Recorders.Send, All.Recorders.Receive, {}

    Test:Type(Remote, "Instance", "the RemoteFunction Ask of the lobby")

    for _ = 1, MostTurns do
        if IsDecided(Send) and IsDecided(Receive) then
            break
        end

        local Mark: string = NewMark()

        Send.Mark, Receive.Mark = Mark, Mark
        task.wait(Values.RandomNumber(10, 30) / 100)

        local Turn: Turn? = RunTurn(Test, Remote, Mark)

        if not Turn then
            All.IsUnanswered = true
            break
        end

        table.insert(Turns, Turn)
    end

    for _, v: Recorder in { Send, Receive } do
        v.IsReal = v.HasMark or IsLouder(v, Turns)
    end
end

local function Observe(Test: Test, Source: Source): Observation
    local WasQuiet: boolean = Source == "Signal" and IsHookQuiet
    local Started: number, ReceiveLimit: number = os.clock(), Lobby.Exists() and 2.5 or 4
    local Send, Receive = PacketRecorder.Open(Test, "Send", Source), PacketRecorder.Open(Test, "Receive", Source)
    local All: Observation = {
        Recorders = {
            Send = Send,
            Receive = Receive,
        },
        IsUnanswered = false,
    }

    Test:Until(function()
        if not IsSettled(Send) then
            return false
        end

        return IsSettled(Receive) or Receive.Count == 0 and os.clock() - Started >= ReceiveLimit
    end, WasQuiet and 2 or 8)

    if Lobby.Exists() then
        AskServer(Test, All)
    end

    PacketRecorder.Close(Send)
    PacketRecorder.Close(Receive)
    IsHookQuiet = Source == "Hook" and Send.Count + Receive.Count == 0

    return All
end

local Observations: { [Source]: (Test: Test) -> Observation } = {
    Hook = Proof.Shared(function(Test: Test): Observation
        return Observe(Test, "Hook")
    end),
    Signal = Proof.Shared(function(Test: Test): Observation
        return Observe(Test, "Signal")
    end),
}

local function RecorderOf(Test: Test, Source: Source, Direction: Direction): Recorder
    return Observations[Source](Test).Recorders[Direction]
end

local function CheckOpen(Test: Test, Direction: Direction, Recorder: Recorder): Recorder
    local Add: string = PacketRecorder.Directions[Direction].Add

    if Recorder.Missing then
        Test:Skip(`this check also needs {Recorder.Missing}, which this executor does not have`)
    end

    if not Recorder.Problem then
        return Recorder
    end

    if RakNet.SourceOf(Test) == "Signal" then
        Test:Fail("Connect with a function", "a connection and no error", Recorder.Problem)
    end

    if Test.Definition.Name ~= Add then
        Test:Skip(`{Add} raised an error, so there is no hook to work with`)
    end

    return Test:Fail("a call with a valid callback", "no error", Recorder.Problem)
end

function RakNet.Listen(Test: Test, Direction: Direction): Recorder
    return CheckOpen(Test, Direction, PacketRecorder.Open(Test, Direction, RakNet.SourceOf(Test)))
end

function RakNet.HasHookTraffic(Test: Test, Direction: Direction): boolean
    return RakNet.IsReady(RecorderOf(Test, "Hook", Direction))
end

function RakNet.Traffic(Test: Test, Direction: Direction): Recorder
    RakNet.Require(Test)

    local Recorder = CheckOpen(Test, Direction, RecorderOf(Test, RakNet.SourceOf(Test), Direction))

    if not RakNet.IsReady(Recorder) then
        Test:Skip("there were not enough packets for this check. Turn the packet library on, or join an online game")
    end

    return Recorder
end

local function CheckAgainstHooks(Test: Test, Direction: Direction, Recorder: Recorder): ()
    local Hook, Add: string = RecorderOf(Test, "Hook", Direction), PacketRecorder.Directions[Direction].Add

    if RakNet.IsReady(Hook) then
        Test:Fail("the packets of the signal", `3 or more, because a callback of {Add} gets them`, `{Recorder.Count}`)
    end

    if not Hook.Missing then
        Test:Skip(`{Add} does not get enough packets either, and its own checks count that`)
    end
end

function RakNet.AddWrongCallback(Test: Test, Direction: Direction, Value: unknown): ()
    Test.Target(Value)
    pcall(PacketRecorder.FindHook(PacketRecorder.Directions[Direction].Remove), Value)
end

function RakNet.CheckTraffic(Test: Test, Direction: Direction): ()
    RakNet.Require(Test)

    local Source: Source = RakNet.SourceOf(Test)
    local All: Observation = Observations[Source](Test)
    local Recorder = CheckOpen(Test, Direction, All.Recorders[Direction])

    if RakNet.IsReady(Recorder) then
        Test:True(true, "the packets that arrived")
        return
    end

    if Source == "Signal" then
        CheckAgainstHooks(Test, Direction, Recorder)
    end

    local What: string = "the packets while the check waited"

    if Recorder.Count > 0 then
        local Problem: string = Recorder.Count < 3 and "" or ", all with the same payload"

        Test:Fail(What, "at least 3 packets with 2 different payloads", `{Recorder.Count}{Problem}`)
    end

    if Direction == "Send" and IsEnabled() then
        Test:Fail(What, "packets, because the library says that it is on", "no packet")
    end

    if Direction == "Send" and All.Recorders.Receive.Count > 0 then
        Test:Fail(What, "packets, because packets of the server arrive at the same time", "no packet")
    end

    if Source == "Hook" and pcall(function(): ()
        RakNet.AddWrongCallback(Test, Direction, {})
    end) then
        Test:Fail(What, "packets, or at least an error for a table as the callback", "no packet and no error")
    end

    if Direction == "Receive" then
        Test:Skip("no packet was seen. A receive hook can be silent when the client uses RakNet as its transport")
    end

    Test:Skip("no packet was seen. Turn the packet library on, or join an online game")
end

function RakNet.CheckRemote(Test: Test, Direction: Direction): ()
    RakNet.Require(Test)

    local All: Observation = Observations[RakNet.SourceOf(Test)](Test)
    local Recorder = CheckOpen(Test, Direction, All.Recorders[Direction])

    Lobby.Need(Test, Marked)

    if Recorder.Count == 0 then
        Test:Skip("no packet was seen, so there is no data to compare. See the first check")
    elseif All.IsUnanswered then
        Test:Skip("the server of the lobby did not answer in time")
    end

    Test:True(Recorder.IsReal, "the packets have the random bytes that a RemoteFunction carried just now")
end

local function DirectionsOf(Test: Test): { Direction }
    for Direction: Direction, Names: PacketRecorder.Names in PacketRecorder.Directions do
        if table.find({ Names.Signals[1], Names.Add, Names.Remove }, Test.Definition.Name) then
            return { Direction }
        end
    end

    return { "Send", "Receive" }
end

function RakNet.NeedPackets(Test: Test): ()
    Lobby.Need(Test, Marked)

    local Sources: { Source } = #DirectionsOf(Test) == 1 and { RakNet.SourceOf(Test) } or { "Hook", "Signal" }

    for _, Source: Source in Sources do
        for _, Direction: Direction in DirectionsOf(Test) do
            if RecorderOf(Test, Source, Direction).IsReal then
                return
            end
        end
    end

    Test:Skip("no packet had the data of a remote, so nothing proves that this library sees the packets of the game")
end

return RakNet
