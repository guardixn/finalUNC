local Instances = require("@finalUNC/Support/Instances")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"gethui">

local function AddGui(Test: Test, Container: any): (any, string)
    local Name: string = Test:Random()
    local Gui = Test:Make("ScreenGui", {
        Name = Name,
        DisplayOrder = -1000,
        ResetOnSpawn = false,
    })

    Test:Runs("a write of the container to ScreenGui.Parent", function()
        Gui.Parent = Container
    end)

    return Gui, Name
end

local function PlayerGui(Test: Test): any
    local Found = Instances.LocalPlayer(Test):FindFirstChildOfClass("PlayerGui")

    if not Found then
        Test:Skip("this game has no PlayerGui yet")
    end

    return Found
end

local function IsDrawn(Test: Test, Container: any): boolean
    local Label = Test:Make("ImageLabel", {
        Size = UDim2.fromOffset(1, 1),
        BackgroundTransparency = 1,
        Image = "rbxasset://textures/face.png",
        Parent = AddGui(Test, Container),
    })

    return Test:Until(function()
        return Label.IsLoaded
    end)
end

local Definition: Types.Definition = {
    Name = "gethui",
    Category = "Instances",
    Tier = "Standard",
    Aliases = { "get_hidden_gui", "gethiddengui", "gethiddenui", "get_hidden_ui", "get_hui" },
    Purpose = "Returns a container for GUI objects that game scripts cannot find easily",
    Signature = "gethui(): BasePlayerGui | Folder",
    Cases = {
        {
            Name = "holds a ScreenGui",
            Level = "Core",
            Expect = "a ScreenGui can have the container as its Parent, and FindFirstChild finds it there",
            Fix = "Give user threads an identity that can write to the container, and return an object that can have children. If CoreGui is not ready, wait for it. Do not return nil",
            Run = function(Test: Test)
                local Container = Test:Type(Test:Runs("gethui", Test.Target), "Instance", "the return value")
                local Gui, Name: string = AddGui(Test, Container)

                Test:True(Container:FindFirstChild(Name) == Gui, "FindFirstChild on the container == the ScreenGui")
            end,
        },
        {
            Name = "shows a GUI on the screen",
            Level = "Core",
            Expect = "Roblox draws a ScreenGui in the container, so ImageLabel.IsLoaded of an image in it becomes true",
            Fix = "Put the container into CoreGui, or use a hidden BasePlayerGui. Roblox does not draw a GUI in a Folder without a parent or in a storage service",
            Run = function(Test: Test)
                local Container = Test:Type(Test:Runs("gethui", Test.Target), "Instance", "the return value")
                local Success: boolean = IsDrawn(Test, Container)

                if not Success and not IsDrawn(Test, PlayerGui(Test)) then
                    Test:Skip("Roblox draws no image now, not even in PlayerGui. Is the window minimized?")
                end

                Test:True(Success, "Roblox loaded the image of the container in 3 seconds")
            end,
        },
        {
            Name = "container is not in PlayerGui",
            Level = "Core",
            Expect = "a ScreenGui in the container is not a descendant of PlayerGui",
            Fix = "Put the container into CoreGui, or use a hidden BasePlayerGui. Each game script can read PlayerGui",
            Run = function(Test: Test)
                local Container = Test:Type(Test:Runs("gethui", Test.Target), "Instance", "the return value")
                local Gui = AddGui(Test, Container)

                Test:Type(Gui.Parent, "Instance", "Parent of the ScreenGui")
                Test:False(Gui:IsDescendantOf(PlayerGui(Test)), "the ScreenGui is a descendant of PlayerGui")
            end,
        },
        {
            Name = "each call gives the same container",
            Level = "Strict",
            Expect = "a ScreenGui that you add through the first result is found through the second result",
            Fix = "Make the container one time and keep it with lua_ref. Do not make a new Folder on each call",
            Run = function(Test: Test)
                local Gui, Name: string = AddGui(Test, Test:Type(Test.Target(), "Instance", "the first result"))
                local Second = Test:Type(Test.Target(), "Instance", "the second result")

                Test:True(Second:FindFirstChild(Name) == Gui, "FindFirstChild on the second result == the ScreenGui")
            end,
        },
    },
}

return Definition
