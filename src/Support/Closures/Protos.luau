local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Function = ExecutorTypes.Function

export type Sample = {
    Outer: Function,
    Read: () -> unknown,
}

local Protos = {}

local function Hook(): string
    return "Hooked"
end

function Protos.Call(Action: Function, ...: any): ...any
    return Action(...)
end

function Protos.TextsOf(Test: Types.Test, Proto: any): { [unknown]: unknown }
    local Texts: { [unknown]: unknown } = {}
    local _, Name: unknown = pcall(Witness.Game(Test).debug.info, Proto, "n")
    local ReadConstants = Test:Find("debug.getconstants") or not Lobby.Exists() and Test:Need("debug.getconstants")

    for Key: unknown, v: unknown in next, ReadConstants and ReadConstants(Proto) or {} do
        Texts[Key] = v
    end

    Texts.Name = Name

    return Texts
end

function Protos.GetProto(Test: Types.Test, Outer: Function, Index: number): any
    local GetProto: Function = Test:Need("debug.getproto")
    local Success: boolean, Proto: any = pcall(GetProto, Outer, Index)

    if not Success or Proto == nil then
        Test:Skip("this check also needs a debug.getproto that works, also for the functions of the game")
    end

    Test:Defer(function(): ()
        pcall(Env.Find("restoreproto"), Proto)
    end)

    return Proto
end

local function CanUndoHook(): boolean
    local function Outer(Value: unknown): () -> unknown
        return function(): unknown
            return Value
        end
    end

    local _, Proto: any = pcall(Env.Find("debug.getproto"), Outer, 1)

    pcall(Env.Find("hookproto"), Proto, Hook)
    pcall(Env.Find("restoreproto"), Proto)

    return Protos.Call(Outer, 5)() == 5
end

function Protos.GameSample(Test: Types.Test): Sample
    if Lobby.Exists() then
        local Outer: Function = Judge.Sealed(Test).Outer

        return {
            Outer = Outer,
            Read = function(): unknown
                return Outer()()
            end,
        }
    end

    local GetFlag: Function = Judge.NeedDefault(Test, "FlagUtil", "CommonUtils", "getUserFlag")

    if not CanUndoHook() then
        Test:Unproven("restoreproto does not undo a hook here, so finalUNC changes no function of this game")
    end

    return {
        Outer = GetFlag,
        Read = function(): unknown
            return GetFlag("UserFinalFlag")
        end,
    }
end

function Protos.Prove(Test: Types.Test): ()
    if Lobby.Exists() then
        Protos.GetProto(Test, Judge.Sealed(Test).Outer, 1)
    end
end

local function HookAndRead(Test: Types.Test, Outer: Function, Index: number, Read: () -> unknown): any
    local Proto = Protos.GetProto(Test, Outer, Index)
    local Success: boolean = pcall(Test:Need("hookproto"), Proto, Hook)

    if not Success or Read() ~= "Hooked" then
        Test:Skip("this check also needs a hookproto that works")
    end

    return Proto
end

function Protos.HookInner(Test: Types.Test, Outer: Function, Index: number): any
    return HookAndRead(Test, Outer, Index, function(): unknown
        local Inner: Function = select(Index, Outer(5))

        return Inner()
    end)
end

function Protos.HookSample(Test: Types.Test, Sample: Sample): any
    return HookAndRead(Test, Sample.Outer, 1, Sample.Read)
end

return Protos
