local Definitions = require("@finalUNC/Definitions")
local Display = require("@finalUNC/Session/Display")
local Env = require("@finalUNC/Shared/Env")
local Flight = require("@finalUNC/Session/Flight")
local Invite = require("@finalUNC/Window/Invite")
local Progress = require("@finalUNC/Session/Progress")
local Safe = require("@finalUNC/Shared/Safe")
local Selection = require("@finalUNC/Settings/Selection")
local Session = require("@finalUNC/Session")
local SessionTypes = require("@finalUNC/Session/Types")
local Settings = require("@finalUNC/Settings")
local TestFiles = require("@finalUNC/Test/TestFiles")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local WindowTypes = require("@finalUNC/Window/Types")

local Main = {
    Definitions = Definitions,
}

local Warn: (...any) -> () = warn

local function DescribeCrash(Names: { string }): string
    if #Names == 1 then
        return `the last run stopped during {Names[1]}. That function can crash Roblox, unless you closed the game yourself`
    end

    return `the last run stopped while these functions ran: {table.concat(Names, ", ")}. One of them can crash Roblox, unless you closed the game yourself. Set Debug = true to run them one at a time`
end

local function Run(
    Options: Types.Options,
    Problems: { string },
    Restart: SessionTypes.Restart,
    Spot: WindowTypes.Spot?
): ()
    local Jobs: { Types.Job } = Selection.Pick(Options, Definitions, Problems)

    if Options.Seed == 0 then
        Options.Seed = Values.RandomNumber(1, 999999)
    end

    Values.Reseed(Options.Seed)

    local Current: SessionTypes.Session = Session.New(Options, Jobs, Definitions)

    if Options.Window then
        Current:OpenWindow(Restart, Spot)
    end

    local Crashed: { string } = Flight.Start()

    if #Crashed > 0 then
        table.insert(Problems, DescribeCrash(Crashed))
    end

    TestFiles.ClearAll()

    for _, v: string in Problems do
        Current:Notice(v)
    end

    Current:Run(Jobs)

    if Options.Teleport then
        Current:Teleport()
    end
end

local function Launch(Given: Types.Options, Problems: { string }, Spot: WindowTypes.Spot?): ()
    Progress.KeepRunning()

    local function Restart(Choice: Types.Choice, IsLenient: boolean, Place: WindowTypes.Spot?): boolean
        if Progress.IsRunning() then
            return false
        end

        task.spawn(Launch, Settings.For(Choice, IsLenient, Given), {}, Place)

        return true
    end

    local Success: boolean, Problem: unknown, Stack: string = Safe.Try(function(): ()
        Run(Settings.Copy(Given), Problems, Restart, Spot)
    end)

    shared.finalUNCRunning = nil

    if not Success then
        Warn(
            `finalUNC stopped with an internal error: {tostring(
                Problem or "xpcall does not call the function that it gets"
            )}\n{Stack}`
        )
    end
end

function Main.Start(): ()
    if Progress.IsRunning() then
        Warn("finalUNC is already running. Wait until it finishes.")
        return
    end

    Env.Learn(Definitions)

    local Options: Types.Options, Problems: { string } = Settings.Read()

    if Options.Window and Options.Invite and Invite.IsNeeded() then
        Progress.KeepRunning()
        Invite.Show(Display.CopyText)
    end

    Launch(Options, Problems)
end

return Main
