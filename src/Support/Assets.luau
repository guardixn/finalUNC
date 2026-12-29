local Bytes = require("@finalUNC/Support/Bytes")
local Env = require("@finalUNC/Core/Env")
local Proof = require("@finalUNC/Support/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local Assets = {}

local OwnImage: string, OwnSound: string = "rbxasset://textures/face.png", "rbxasset://sounds/action_jump.mp3"
local FrameSeconds: number = 0.024
local SilentFrame: string = `\255\251\20\196{string.rep("\0", 92)}`
local WaveFrame: string = string.rep("\0", 384)

Assets.Red = Bytes.FromHex([[
    89504e470d0a1a0a0000000d4948445200000008000000080806000000c40fbe8b000000124944415478da
    63f8cfc0f01f1f6618190a00c2d77f81d50332fd0000000049454e44ae426082
]])

Assets.Blue = Bytes.FromHex([[
    89504e470d0a1a0a0000000d4948445200000008000000080806000000c40fbe8b000000114944415478da
    636060f8ff1f3f1e110a0043577f81e6b4ea250000000049454e44ae426082
]])

function Assets.IsContent(Id: any): boolean
    return type(Id) == "string" and (string.find(Id, "^rbxasset://.") or string.find(Id, "^rbxtemp://.")) ~= nil
end

local function IsDrawn(Test: Types.Test, Id: any): boolean
    local Player = game:GetService("Players").LocalPlayer
    local Screens: any = Player and Player:FindFirstChildOfClass("PlayerGui")

    if not Screens then
        Test:Skip("this game has no PlayerGui, so Roblox draws no image")
    end

    local Screen = Test:Make("ScreenGui", {
        Parent = Screens,
    })
    local Label = Test:Make("ImageLabel", {
        Size = UDim2.fromOffset(8, 8),
        BackgroundTransparency = 1,
        Image = Id,
        Parent = Screen,
    })

    return Test:Until(function(): boolean
        return Label.IsLoaded
    end, 3)
end

function Assets.CheckImage(Test: Types.Test, Id: any): ()
    Test:Type(Id, "string", "the return value")

    if not IsDrawn(Test, OwnImage) then
        Test:Skip(`this client does not draw its own image {OwnImage}, so nothing shows if it can load another one`)
    end

    Test:True(IsDrawn(Test, Id), "IsLoaded of an ImageLabel with the returned content ID")
end

local Sounds: { any } = {
    {
        Extension = ".mp3",
        Make = function(Frames: number): string
            return string.rep(SilentFrame, Frames)
        end,
    },
    {
        Extension = ".wav",
        Make = function(Frames: number): string
            local Data: string = string.rep(WaveFrame, Frames)
            local Settings: string = string.pack("<I4I2I2I4I4I2I2", 16, 1, 1, 8000, 16000, 2, 16)

            return string.pack("<c4I4c8", "RIFF", #Data + 36, "WAVEfmt ")
                .. Settings
                .. string.pack("<c4s4", "data", Data)
        end,
    },
}

local function ReadLength(Test: Types.Test, Id: any): number
    local Sound = Test:Make("Sound", {
        SoundId = Id,
        Parent = game:GetService("SoundService"),
    })

    Test:Until(function(): boolean
        return Sound.TimeLength > 0
    end, 2)

    return Sound.TimeLength
end

local function FindSoundProblem(Test: Types.Test, Store: (string, string) -> any): string?
    local Problem: string? = nil

    for _, v: any in Sounds do
        local Frames: number = Values.RandomNumber(40, 400)
        local Id = Store(v.Make(Frames), v.Extension)
        local Length: number = type(Id) == "string" and Id ~= "" and ReadLength(Test, Id) or 0

        if math.abs(Length - Frames * FrameSeconds) < FrameSeconds / 2 then
            return nil
        end

        Problem = Problem
            or string.format("%.3f seconds for an %s file of %.3f seconds", Length, v.Extension, Frames * FrameSeconds)
    end

    return Problem
end

local function CanReadSounds(Test: Types.Test): boolean
    return ReadLength(Test, OwnSound) > 0
end

function Assets.CheckSound(Test: Types.Test, Store: (string, string) -> any): ()
    if not CanReadSounds(Test) then
        Test:Skip(`this client does not load its own sound {OwnSound}, so nothing shows if it can load another one`)
    end

    local Correct: string = "the length of the sound in the file"

    Test:Equal(FindSoundProblem(Test, Store) or Correct, Correct, "TimeLength of a Sound with the returned content ID")
end

Assets.NeedDisk = Proof.Once(function(Test: Types.Test): string?
    local Write: any, GetAsset: any = Env.Find("writefile"), Env.Find("getcustomasset")

    if not Write or not GetAsset then
        return "only a file that Roblox loads proves that it is on the disk, and this needs writefile and getcustomasset"
    elseif not CanReadSounds(Test) then
        return `this client does not load its own sound {OwnSound}, so nothing proves that a file is on the disk`
    end

    local Problem: string? = FindSoundProblem(Test, function(Data: string, Extension: string): any
        local Path: string = Test:Path(Extension)

        pcall(Write, Path, Data)

        local Success: boolean, Id: any = pcall(GetAsset, Path)

        return Success and Id or ""
    end)

    return Problem
        and "Roblox does not load a file from writefile and getcustomasset, so nothing proves that files are on the disk. Look at the results of getcustomasset and writefile first"
end)

return Assets
