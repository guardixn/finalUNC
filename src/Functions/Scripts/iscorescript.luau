local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"iscorescript">

local function FindInCoreGui(ClassName: string): any
    for _, v: any in game:GetService("CoreGui"):GetDescendants() do
        if v.ClassName == ClassName then
            return v
        end
    end

    return nil
end

local Definition: Types.Definition = {
    Name = "iscorescript",
    Category = "Scripts",
    Tier = "Extended",
    Purpose = "Says if a script belongs to Roblox and not to the game",
    Signature = "iscorescript(Script: LuaSourceContainer): boolean",
    Cases = {
        {
            Name = "a LocalScript is not a CoreScript",
            Level = "Core",
            Expect = "a new LocalScript gives exactly false",
            Fix = "Return a boolean in each case. Push false for a normal script, not nil and not the script",
            Run = function(Test: Test)
                local Result = Test:Runs("iscorescript on a LocalScript", Test.Target, Test:Make("LocalScript"))

                Test:False(Result, "the result for a LocalScript")
            end,
        },
        {
            Name = "a ModuleScript is not a CoreScript",
            Level = "Core",
            Expect = "a new ModuleScript gives exactly false",
            Fix = "ModuleScript does not inherit from BaseScript. Handle it as its own class and return false for a module of the game",
            Run = function(Test: Test)
                local Result = Test:Runs("iscorescript on a ModuleScript", Test.Target, Test:Make("ModuleScript"))

                Test:False(Result, "the result for a ModuleScript")
            end,
        },
        {
            Name = "finds a script of Roblox",
            Level = "Core",
            Expect = "a CoreScript in CoreGui gives exactly true. If the call refuses that class, a ModuleScript in CoreGui gives exactly true",
            Fix = "Compare the class name of the instance with CoreScript, or look for CoreGui above the instance. Do not test for BaseScript, because LocalScript inherits from it too",
            Run = function(Test: Test)
                local Success: boolean, Core: any = pcall(FindInCoreGui, "CoreScript")

                if not Success or not Core then
                    Test:Skip("this check found no CoreScript in CoreGui, so only the result false was checked")
                end

                local Accepted: boolean, Result: any = pcall(Test.Target, Core)
                local Module = FindInCoreGui("ModuleScript")

                if not Accepted and Module then
                    Test:Note("the call refuses the class CoreScript, so this check used a ModuleScript in CoreGui")
                    Result = Test:Runs("iscorescript on a ModuleScript in CoreGui", Test.Target, Module)
                end

                Test:True(Result, "the result for a script of Roblox in CoreGui")
            end,
        },
        {
            Name = "does not trust the name",
            Level = "Strict",
            Expect = "LocalScripts with the names CoreScript and StarterScript give false",
            Fix = "Read the class of the instance, not its Name. Every script can have the name of a CoreScript",
            Run = function(Test: Test)
                for _, v: string in { "CoreScript", "StarterScript" } do
                    local Script = Test:Make("LocalScript", {
                        Name = v,
                    })

                    local Result = Test:Runs(`iscorescript on a LocalScript named {v}`, Test.Target, Script)

                    Test:False(Result, `the result for the name {v}`)
                end
            end,
        },
    },
}

return Definition
