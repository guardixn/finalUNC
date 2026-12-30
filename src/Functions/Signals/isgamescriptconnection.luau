local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Instances = require("@finalUNC/Support/Instances/Instances")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"isgamescriptconnection">
type Connection = ExecutorTypes.Connection
type Signal = RBXScriptSignal<...any>

local function FindConnection(
    Test: Test,
    Sources: { Signal },
    IsWanted: (Connection: Connection) -> boolean
): Connection?
    local GetConnections = Signals.NeedEntry(Test)

    for _, Source: Signal in Sources do
        for _, v: Connection in GetConnections(Source) do
            if IsWanted(v) then
                return v
            end
        end
    end

    return nil
end

local Definition: Types.Definition = {
    Name = "isgamescriptconnection",
    Category = "Signals",
    Tier = "Optional",
    Aliases = { "is_game_script_connection" },
    Purpose = "Tells you if a game script made a connection, and not a CoreScript",
    Signature = "isgamescriptconnection(Connection: Connection): boolean",
    Cases = {
        {
            Name = "is true for a game script",
            Level = "Core",
            Expect = "exactly true for a connection of a script in PlayerScripts, such as the script Signals of the lobby",
            Fix = "Read the identity or the script of the thread that called Connect. A LocalScript of the game is not a CoreScript",
            Run = function(Test: Test)
                local Player, Service = Instances.LocalPlayer(Test), game:GetService("UserInputService")
                local Game, Prefix: string = Witness.Game(Test), `Players.{Player.Name}.PlayerScripts.`
                local Sources: { Signal } = {
                    Player.CharacterAdded,
                    Service.InputBegan,
                    Service.InputEnded,
                    Service.LastInputTypeChanged,
                }
                local Three = Lobby.Find("Shared", "Objects.Signals.Three")

                if Three then
                    table.insert(Sources, 1, Three.Event)
                end

                local Connection: Connection = FindConnection(Test, Sources, function(Connection: Connection): boolean
                    local Action = Connection.Function
                    local Source: string? = Action and Game.debug.info(Action, "s")

                    return Source ~= nil and string.sub(Source, 1, #Prefix) == Prefix
                end) or Test:Skip(
                    "no script in PlayerScripts has a connection that this check can find"
                )

                Test:True(Test.Target(Connection), "the result for a connection of a script in PlayerScripts")
            end,
        },
        {
            Name = "is false for a CoreScript",
            Level = "Core",
            Expect = "a Luau connection that only a CoreScript can have made gives exactly false",
            Fix = "A CoreScript runs with a higher identity and in a different Luau state. Do not return true for each Luau slot",
            Run = function(Test: Test)
                local Player = Instances.LocalPlayer(Test)
                local Sources: { Signal } = {
                    Env.Read(Player.Parent, "FriendRequestEvent"),
                    Env.Read(Player, "FriendStatusChanged"),
                    Env.Read(Player, "BlockListChanged"),
                }

                if not game:FindFirstChildWhichIsA("Actor", true) then
                    table.insert(Sources, game:GetService("UserInputService").InputBegan)
                end

                local Connection: Connection = FindConnection(Test, Sources, function(Connection: Connection): boolean
                    return Connection.LuaConnection and Connection.ForeignState
                end) or Test:Skip("no CoreScript has a connection that this check can find")

                Test:False(Test.Target(Connection), "the result for a CoreScript connection")
            end,
        },
        {
            Name = "gives a boolean",
            Level = "Strict",
            Expect = "a connection that this script made gives true or false, not nil and not an error",
            Fix = "Push a boolean for each Luau connection. Lynx gives false for a connection of the executor, and no other document names the answer",
            Run = function(Test: Test)
                local Link = Signals.Link(Test)
                local Result = Signals.Call(Test, "isgamescriptconnection", Test.Target, Link)

                Test:Type(Result, "boolean", "the return value")
            end,
        },
    },
}

return Definition
