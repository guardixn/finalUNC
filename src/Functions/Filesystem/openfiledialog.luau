local FileDialogs = require("@finalUNC/Support/Files/FileDialogs")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"openfiledialog">

local Definition: Types.Definition = {
    Name = "openfiledialog",
    Category = "Filesystem",
    Tier = "Optional",
    Lane = "Solo",
    Timeout = 75,
    OptIn = "Prompt",
    Purpose = "Shows the window of the system to open a file and returns the file that the user chose",
    Signature = "openfiledialog(Options: any?): any?",
    Cases = {
        {
            Name = "Cancel gives nothing",
            Level = "Core",
            Expect = "the call waits for the user, and a click on Cancel gives nil or an empty table",
            Fix = "On Windows, show IFileOpenDialog and wait for it. Show returns HRESULT_FROM_WIN32(ERROR_CANCELLED) after Cancel: return nil then, and do not raise an error",
            Run = FileDialogs.CheckCancel,
        },
        {
            Name = "a chosen file gives a result",
            Level = "Core",
            Expect = "after you choose a file, the result is not nil and not an empty table",
            Fix = "Read the path with GetResult and GetDisplayName(SIGDN_FILESYSPATH) after Show returns S_OK, and give the script an object or the path",
            Run = function(Test: Test)
                FileDialogs.Choose(Test, "finalUNC: choose any file. Nothing happens to it")
            end,
        },
        {
            Name = "the game continues while the window is open",
            Level = "Strict",
            Expect = "only the calling thread waits, and at least 5 frames run in one second",
            Fix = "Call Show on a worker thread that called CoInitializeEx with COINIT_APARTMENTTHREADED. Yield the Luau thread and resume it on the scheduler with the result",
            Run = FileDialogs.CheckFrames,
        },
    },
}

return Definition
