local Compile = require("@finalUNC/Support/Closures/Compile")
local Env = require("@finalUNC/Shared/Env")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")
local Witness = require("@finalUNC/Support/Proof/Witness")

local function RunLimited(Test: Types.Test, Action: () -> ()): string
    local GetIdentity = Test:Need("getthreadidentity")

    Test:Need("setthreadidentity")

    if Identity.Attempt(Action) ~= "returned" then
        Test:Skip("this action does not work at identity 8 either, so the comparison proves nothing")
    end

    local Level: number?, Result: string = nil, "waiting"

    Identity.Attempt(function()
        Level = GetIdentity()
        Result = pcall(Action) and "the action worked" or "an error"
    end, 2, 2)

    if Level ~= 2 then
        Test:Skip("setthreadidentity cannot give a thread identity 2, so this check cannot act as a game script")
    end

    return Result
end

local Definition: Types.Definition = {
    Name = "Game scripts stay limited",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Keeps the powers of the executor away from the scripts of the game",
    Signature = "executor functions and rights that a game script must not have",
    Cases = {
        {
            Name = "executor functions are hidden from game scripts",
            Level = "Core",
            Expect = "a game script gets nil when it reads the name of an executor function, such as getgenv, hookfunction, writefile or request",
            Fix = "Put the functions in the global table of the executor, not in the globals of the main Luau state. The executor table can use the game globals as its __index, but never the other way",
            Run = function(Test: Types.Test)
                local Game, Found: { string } = Witness.Game(Test), {}

                for _, v: string in Vulnerabilities.Functions do
                    if not string.find(v, ".", 1, true) and Env.Read(Game, v) ~= nil then
                        table.insert(Found, v)
                    end
                end

                Test:Equal(table.concat(Found, ", "), "", "the executor functions that a game script can read")
                Security.NeedPower(Test)
            end,
        },
        {
            Name = "new executor globals stay out of the game",
            Level = "Core",
            Expect = "a value that a script puts in getgenv is not there for a game script",
            Fix = "Make a new table for the executor globals. If getgenv returns the global table of the main state, each game script can read and change the values of your scripts",
            Run = function(Test: Types.Test)
                local Game, Shared, Name: string = Witness.Game(Test), Test:Need("getgenv")(), Values.RandomName()

                Test:Defer(function()
                    Shared[Name] = nil
                end)

                Shared[Name] = true

                Test:Equal(Env.Read(Game, Name), nil, "the new global in a game script")
                Security.NeedPower(Test)
            end,
        },
        {
            Name = "a game script cannot use game:HttpGet",
            Level = "Core",
            Expect = "in the finalUNC lobby, a game script that reads game.HttpGet gets an error or nil, and no function",
            Fix = "Answer the name HttpGet in the metamethods of game only for threads of the executor. With it, a game script can send web requests from the PC of the user",
            Run = function(Test: Types.Test)
                Test:Need("game.HttpGet")

                local Success: boolean, Result: unknown = pcall(Witness.Index, Test, game, "HttpGet")

                Test:False(Success and type(Result) == "function", "whether a game script gets the function HttpGet")
                Security.NeedPower(Test)
            end,
        },
        {
            Name = "the game has its own loadstring",
            Level = "Core",
            Expect = "loadstring in a game script is not the loadstring of the executor",
            Fix = "Keep the loadstring of Roblox in the main state, which does not compile code on the client. Register your own version only in the executor globals",
            Run = function(Test: Types.Test)
                local Game, Load = Witness.Game(Test), Test:Need("loadstring")

                Compile.Need(Test, "return 1")
                Test:False(
                    Values.Has({ Env.Read(Game, "loadstring") }, Load),
                    "the loadstring of the executor in a game script"
                )
            end,
        },
        {
            Name = "a game script cannot read a protected property",
            Level = "Core",
            Expect = "a script of the lobby gets an error when it reads ScreenGui.OnTopOfCoreBlur, which only Roblox scripts can use",
            Fix = "Give the rights only to the threads of your own scripts. This error is gone when a patch turns off the permission check of Roblox for the full process, and then each game script has full rights",
            Run = function(Test: Types.Test)
                local Screen = Test:Make("ScreenGui", {
                    Name = Values.RandomName(),
                })

                Test:Equal(
                    Witness.Index(Test, Screen, "Name"),
                    Screen.Name,
                    "a normal property that a game script reads"
                )

                local IsOpen: boolean = pcall(function()
                    Witness.Index(Test, Screen, "OnTopOfCoreBlur")
                end)

                Test:False(IsOpen, "the success of a game script that reads a protected property")
                Security.NeedPower(Test)
            end,
        },
        {
            Name = "identity 2 cannot call Roblox methods",
            Level = "Strict",
            Expect = "UserInputService:GetPlatform, which only core scripts can call, raises an error at identity 2",
            Fix = "There are two possible causes. setthreadidentity changes the identity number but not the capabilities of the thread, or the executor turned off the permission check of Roblox for all threads. The second one gives each game script full rights. Set the capabilities on your own threads only",
            Run = function(Test: Types.Test)
                Test:Equal(
                    RunLimited(Test, function()
                        game:GetService("UserInputService"):GetPlatform()
                    end),
                    "an error",
                    "a call of UserInputService:GetPlatform at identity 2"
                )
            end,
        },
        {
            Name = "identity 2 cannot write protected properties",
            Level = "Strict",
            Expect = "a write to RobloxLocked, which only plugins and core scripts can change, raises an error at identity 2",
            Fix = "Change the capabilities of the thread together with its identity. Do not patch the property check of Roblox, because the patch also applies to game scripts",
            Run = function(Test: Types.Test)
                local Object = Test:Make("StringValue")

                Test:Equal(
                    RunLimited(Test, function()
                        Object.RobloxLocked = false
                    end),
                    "an error",
                    "a write to RobloxLocked at identity 2"
                )
            end,
        },
    },
}

return Definition
