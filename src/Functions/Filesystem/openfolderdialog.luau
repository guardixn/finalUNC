local FileDialogs = require("@finalUNC/Support/Files/FileDialogs")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"openfolderdialog">

local Definition: Types.Definition = {
    Name = "openfolderdialog",
    Category = "Filesystem",
    Tier = "Standard",
    Device = "Computer",
    Lane = "Solo",
    Timeout = 75,
    OptIn = "Prompt",
    Purpose = "Shows the window of the system to choose a folder and returns the folder that the user chose",
    Signature = "openfolderdialog(Options: any?): any?",
    Cases = {
        {
            Name = "Cancel gives nothing",
            Level = "Core",
            Expect = "the call waits for the user, and a click on Cancel gives nil or an empty table",
            Fix = "On Windows, show IFileOpenDialog with FOS_PICKFOLDERS and wait for it. After Cancel, return nil and do not raise an error. On macOS, show NSOpenPanel with canChooseDirectories and return nil when its result is NSModalResponseCancel",
            Run = FileDialogs.CheckCancel,
        },
        {
            Name = "a chosen folder gives a result",
            Level = "Core",
            Expect = "after you choose a folder, the result is not nil and not an empty table",
            Fix = "Set FOS_PICKFOLDERS and FOS_FORCEFILESYSTEM with SetOptions before Show. Without the second flag, the user can choose a place without a path, such as This PC. On macOS, set canChooseDirectories to true and canChooseFiles to false",
            Run = function(Test: Test)
                FileDialogs.Choose(Test, "finalUNC: choose any folder. Nothing happens to it")
            end,
        },
        {
            Name = "the game continues while the window is open",
            Level = "Strict",
            Expect = "only the calling thread waits, and at least 5 frames run in one second",
            Fix = "Run the window on its own thread, not on the thread that draws the game. Yield the Luau thread and resume it on the scheduler with the result. On macOS, open the panel on the main thread with beginWithCompletionHandler, because runModal stops the game",
            Run = FileDialogs.CheckFrames,
        },
    },
}

return Definition
