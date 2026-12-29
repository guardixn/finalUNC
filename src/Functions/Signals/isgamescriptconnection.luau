local Env: {[string]: any} = Import("Core/Env")
local Instances: {[string]: any} = Import("Support/Instances")
local Lobby: {[string]: any} = Import("Support/Lobby")
local Signals: {[string]: any} = Import("Support/Signals")

return {
    Name = "isgamescriptconnection",
    Category = "Signals",
    Tier = "Extended",
    Aliases = {"is_game_script_connection"},
    Purpose = "Tells you if a game script made a connection, and not a CoreScript",
    Signature = "isgamescriptconnection(Connection: Connection): boolean",
    Cases = {
        {
            Name = "is true for a game script",
            Level = "Core",
            Expect = "exactly true for a connection of a script in PlayerScripts, such as the script Signals of the lobby",
            Fix = "Read the identity or the script of the thread that called Connect. A LocalScript of the game is not a CoreScript",
            Run = function(Test: any)
                local GetConnections: any, Player: any = Signals.NeedEntry(Test), Instances.LocalPlayer(Test)
                local Service: any = Instances.Service(Test, "UserInputService")
                local Prefix: string = `Players.{Player.Name}.PlayerScripts.`
                local Sources: {any} = {
                    Player.CharacterAdded,
                    Service.InputBegan,
                    Service.InputEnded,
                    Service.LastInputTypeChanged
                }
                local Three: any = Lobby.Find("Shared", "Objects.Signals.Three")

                if Three then
                    table.insert(Sources, 1, Three.Event)
                end

                for _, Source: any in Sources do
                    for _, v: any in GetConnections(Source) do
                        local Action: any = v.Function

                        if type(Action) ~= "function" or string.sub(debug.info(Action, "s"), 1, #Prefix) ~= Prefix then
                            continue
                        end

                        Test:True(Test.Target(v), "the result for a connection of a script in PlayerScripts")
                        return
                    end
                end

                Test:Skip("no script in PlayerScripts has a connection that this check can find")
            end
        },
        {
            Name = "is false for a CoreScript",
            Level = "Core",
            Expect = "a Luau connection that only a CoreScript can have made gives exactly false",
            Fix = "A CoreScript runs with a higher identity and in a different Luau state. Do not return true for each Luau slot",
            Run = function(Test: any)
                local GetConnections: any, Player: any = Signals.NeedEntry(Test), Instances.LocalPlayer(Test)
                local Sources: {any} = {}

                for Name: string, Object: any in {
                    FriendRequestEvent = Player.Parent,
                    FriendStatusChanged = Player,
                    BlockListChanged = Player
                } do
                    Sources[#Sources + 1] = Env.Read(Object, Name)
                end

                if not game:FindFirstChildWhichIsA("Actor", true) then
                    Sources[#Sources + 1] = Instances.Service(Test, "UserInputService").InputBegan
                end

                for _, Source: any in Sources do
                    for _, v: any in GetConnections(Source) do
                        if v.LuaConnection and v.ForeignState then
                            Test:False(Test.Target(v), "the result for a CoreScript connection")
                            return
                        end
                    end
                end

                Test:Skip("no CoreScript has a connection that this check can find")
            end
        },
        {
            Name = "gives a boolean",
            Level = "Strict",
            Expect = "a connection that this script made gives true or false, not nil and not an error",
            Fix = "Push a boolean for each Luau connection. Lynx gives false for a connection of the executor, and no other document names the answer",
            Run = function(Test: any)
                local Link: any = Signals.Link(Test)
                local Result: any = Signals.Call(Test, "isgamescriptconnection", Test.Target, Link)

                Test:Type(Result, "boolean", "the return value")
            end
        }
    }
}