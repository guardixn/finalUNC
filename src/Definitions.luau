-- tools/build.py writes this file. Do not edit it.
local Types = require("@finalUNC/Types")

local Definitions: { Types.Definition } = {}
local Broken: { string }, Reason: unknown = {}, nil

local function Add(Name: string, Load: () -> Types.Definition): ()
    local Success: boolean, Result: Types.Definition = pcall(Load)

    if Success then
        Definitions[#Definitions + 1] = Result
        return
    end

    Broken[#Broken + 1] = Name
    Reason = Reason or Result
end

Add("Functions/Closures/AllFilter.new", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/AllFilter.new")
end)
Add("Functions/Closures/AnyFilter.new", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/AnyFilter.new")
end)
Add("Functions/Closures/ArgCountFilter.new", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/ArgCountFilter.new")
end)
Add("Functions/Closures/ArgumentFilter.new", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/ArgumentFilter.new")
end)
Add("Functions/Closures/CallerFilter.new", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/CallerFilter.new")
end)
Add("Functions/Closures/checkcaller", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/checkcaller")
end)
Add("Functions/Closures/clonefunction", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/clonefunction")
end)
Add("Functions/Closures/comparefunctions", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/comparefunctions")
end)
Add("Functions/Closures/Environments-stay-hidden", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/Environments-stay-hidden")
end)
Add("Functions/Closures/getfilter", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/getfilter")
end)
Add("Functions/Closures/getfunctionbytecode", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/getfunctionbytecode")
end)
Add("Functions/Closures/getfunctionhash", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/getfunctionhash")
end)
Add("Functions/Closures/getfunctionreferences", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/getfunctionreferences")
end)
Add("Functions/Closures/getobjectreferences", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/getobjectreferences")
end)
Add("Functions/Closures/hookfunction", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/hookfunction")
end)
Add("Functions/Closures/hookmetamethod", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/hookmetamethod")
end)
Add("Functions/Closures/hookproto", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/hookproto")
end)
Add("Functions/Closures/InstanceTypeFilter.new", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/InstanceTypeFilter.new")
end)
Add("Functions/Closures/iscclosure", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/iscclosure")
end)
Add("Functions/Closures/isexecutorclosure", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/isexecutorclosure")
end)
Add("Functions/Closures/isfunctionhooked", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/isfunctionhooked")
end)
Add("Functions/Closures/islclosure", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/islclosure")
end)
Add("Functions/Closures/isnewcclosure", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/isnewcclosure")
end)
Add("Functions/Closures/isprotohooked", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/isprotohooked")
end)
Add("Functions/Closures/isstackhidden", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/isstackhidden")
end)
Add("Functions/Closures/isunhookable", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/isunhookable")
end)
Add("Functions/Closures/loadstring", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/loadstring")
end)
Add("Functions/Closures/makeunhookable", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/makeunhookable")
end)
Add("Functions/Closures/NamecallFilter.new", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/NamecallFilter.new")
end)
Add("Functions/Closures/newcclosure", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/newcclosure")
end)
Add("Functions/Closures/newlclosure", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/newlclosure")
end)
Add("Functions/Closures/NotFilter.new", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/NotFilter.new")
end)
Add("Functions/Closures/restorefunction", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/restorefunction")
end)
Add("Functions/Closures/restoreproto", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/restoreproto")
end)
Add("Functions/Closures/setstackhidden", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/setstackhidden")
end)
Add("Functions/Closures/trampoline_call", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/trampoline_call")
end)
Add("Functions/Closures/TypeFilter.new", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/TypeFilter.new")
end)
Add("Functions/Closures/UserdataTypeFilter.new", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/UserdataTypeFilter.new")
end)
Add("Functions/Closures/wrapclosure", function(): Types.Definition
    return require("@finalUNC/Functions/Closures/wrapclosure")
end)
Add("Functions/Debug/debug.getcallstack", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.getcallstack")
end)
Add("Functions/Debug/debug.getconstant", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.getconstant")
end)
Add("Functions/Debug/debug.getconstants", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.getconstants")
end)
Add("Functions/Debug/debug.getinfo", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.getinfo")
end)
Add("Functions/Debug/debug.getproto", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.getproto")
end)
Add("Functions/Debug/debug.getprotos", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.getprotos")
end)
Add("Functions/Debug/debug.getsafeenv", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.getsafeenv")
end)
Add("Functions/Debug/debug.getstack", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.getstack")
end)
Add("Functions/Debug/debug.getupvalue", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.getupvalue")
end)
Add("Functions/Debug/debug.getupvalues", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.getupvalues")
end)
Add("Functions/Debug/debug.info", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.info")
end)
Add("Functions/Debug/debug.isvalidlevel", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.isvalidlevel")
end)
Add("Functions/Debug/debug", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug")
end)
Add("Functions/Debug/debug.setconstant", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.setconstant")
end)
Add("Functions/Debug/debug.setinfo", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.setinfo")
end)
Add("Functions/Debug/debug.setname", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.setname")
end)
Add("Functions/Debug/debug.setproto", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.setproto")
end)
Add("Functions/Debug/debug.setsafeenv", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.setsafeenv")
end)
Add("Functions/Debug/debug.setstack", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.setstack")
end)
Add("Functions/Debug/debug.setupvalue", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/debug.setupvalue")
end)
Add("Functions/Debug/getreg", function(): Types.Definition
    return require("@finalUNC/Functions/Debug/getreg")
end)
Add("Functions/Metatable/getmetafield", function(): Types.Definition
    return require("@finalUNC/Functions/Metatable/getmetafield")
end)
Add("Functions/Metatable/getnamecallmethod", function(): Types.Definition
    return require("@finalUNC/Functions/Metatable/getnamecallmethod")
end)
Add("Functions/Metatable/getrawmetatable", function(): Types.Definition
    return require("@finalUNC/Functions/Metatable/getrawmetatable")
end)
Add("Functions/Metatable/hasmetafield", function(): Types.Definition
    return require("@finalUNC/Functions/Metatable/hasmetafield")
end)
Add("Functions/Metatable/hasmetatable", function(): Types.Definition
    return require("@finalUNC/Functions/Metatable/hasmetatable")
end)
Add("Functions/Metatable/isprotected", function(): Types.Definition
    return require("@finalUNC/Functions/Metatable/isprotected")
end)
Add("Functions/Metatable/isreadonly", function(): Types.Definition
    return require("@finalUNC/Functions/Metatable/isreadonly")
end)
Add("Functions/Metatable/iswritable", function(): Types.Definition
    return require("@finalUNC/Functions/Metatable/iswritable")
end)
Add("Functions/Metatable/makereadonly", function(): Types.Definition
    return require("@finalUNC/Functions/Metatable/makereadonly")
end)
Add("Functions/Metatable/makewritable", function(): Types.Definition
    return require("@finalUNC/Functions/Metatable/makewritable")
end)
Add("Functions/Metatable/setnamecallmethod", function(): Types.Definition
    return require("@finalUNC/Functions/Metatable/setnamecallmethod")
end)
Add("Functions/Metatable/setrawmetatable", function(): Types.Definition
    return require("@finalUNC/Functions/Metatable/setrawmetatable")
end)
Add("Functions/Metatable/setreadonly", function(): Types.Definition
    return require("@finalUNC/Functions/Metatable/setreadonly")
end)
Add("Functions/Threads/getallthreads", function(): Types.Definition
    return require("@finalUNC/Functions/Threads/getallthreads")
end)
Add("Functions/Threads/isexecutorthread", function(): Types.Definition
    return require("@finalUNC/Functions/Threads/isexecutorthread")
end)
Add("Functions/Threads/oth.get_original_thread", function(): Types.Definition
    return require("@finalUNC/Functions/Threads/oth.get_original_thread")
end)
Add("Functions/Threads/oth.get_root_callback", function(): Types.Definition
    return require("@finalUNC/Functions/Threads/oth.get_root_callback")
end)
Add("Functions/Threads/oth.hook", function(): Types.Definition
    return require("@finalUNC/Functions/Threads/oth.hook")
end)
Add("Functions/Threads/oth.is_hook_thread", function(): Types.Definition
    return require("@finalUNC/Functions/Threads/oth.is_hook_thread")
end)
Add("Functions/Threads/oth.is_hooked", function(): Types.Definition
    return require("@finalUNC/Functions/Threads/oth.is_hooked")
end)
Add("Functions/Threads/oth.unhook", function(): Types.Definition
    return require("@finalUNC/Functions/Threads/oth.unhook")
end)
Add("Functions/Threads/runonthread", function(): Types.Definition
    return require("@finalUNC/Functions/Threads/runonthread")
end)
Add("Functions/Environment/filtergc", function(): Types.Definition
    return require("@finalUNC/Functions/Environment/filtergc")
end)
Add("Functions/Environment/getgc", function(): Types.Definition
    return require("@finalUNC/Functions/Environment/getgc")
end)
Add("Functions/Environment/getgenv", function(): Types.Definition
    return require("@finalUNC/Functions/Environment/getgenv")
end)
Add("Functions/Environment/getmenv", function(): Types.Definition
    return require("@finalUNC/Functions/Environment/getmenv")
end)
Add("Functions/Environment/getoriginalenv", function(): Types.Definition
    return require("@finalUNC/Functions/Environment/getoriginalenv")
end)
Add("Functions/Environment/getrenv", function(): Types.Definition
    return require("@finalUNC/Functions/Environment/getrenv")
end)
Add("Functions/Environment/getscriptglobals", function(): Types.Definition
    return require("@finalUNC/Functions/Environment/getscriptglobals")
end)
Add("Functions/Environment/getsenv", function(): Types.Definition
    return require("@finalUNC/Functions/Environment/getsenv")
end)
Add("Functions/Environment/gettenv", function(): Types.Definition
    return require("@finalUNC/Functions/Environment/gettenv")
end)
Add("Functions/Scripts/decompile", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/decompile")
end)
Add("Functions/Scripts/DecompilerFormatter.new", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/DecompilerFormatter.new")
end)
Add("Functions/Scripts/DecompilerOptions.new", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/DecompilerOptions.new")
end)
Add("Functions/Scripts/disassemble", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/disassemble")
end)
Add("Functions/Scripts/game.GetObjects", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/game.GetObjects")
end)
Add("Functions/Scripts/getcallingscript", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/getcallingscript")
end)
Add("Functions/Scripts/getloadedmodules", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/getloadedmodules")
end)
Add("Functions/Scripts/getmodules", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/getmodules")
end)
Add("Functions/Scripts/getrunningscripts", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/getrunningscripts")
end)
Add("Functions/Scripts/getscriptbytecode", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/getscriptbytecode")
end)
Add("Functions/Scripts/getscriptclosure", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/getscriptclosure")
end)
Add("Functions/Scripts/getscriptfromthread", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/getscriptfromthread")
end)
Add("Functions/Scripts/getscripthash", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/getscripthash")
end)
Add("Functions/Scripts/getscripts", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/getscripts")
end)
Add("Functions/Scripts/getscriptthread", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/getscriptthread")
end)
Add("Functions/Scripts/iscorescript", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/iscorescript")
end)
Add("Functions/Scripts/ismoduleloaded", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/ismoduleloaded")
end)
Add("Functions/Scripts/require", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/require")
end)
Add("Functions/Scripts/saveinstance", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/saveinstance")
end)
Add("Functions/Scripts/SaveInstanceOptions.new", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/SaveInstanceOptions.new")
end)
Add("Functions/Scripts/saveplace", function(): Types.Definition
    return require("@finalUNC/Functions/Scripts/saveplace")
end)
Add("Functions/Reflection/getbspval", function(): Types.Definition
    return require("@finalUNC/Functions/Reflection/getbspval")
end)
Add("Functions/Reflection/gethiddenproperties", function(): Types.Definition
    return require("@finalUNC/Functions/Reflection/gethiddenproperties")
end)
Add("Functions/Reflection/gethiddenproperty", function(): Types.Definition
    return require("@finalUNC/Functions/Reflection/gethiddenproperty")
end)
Add("Functions/Reflection/getproperties", function(): Types.Definition
    return require("@finalUNC/Functions/Reflection/getproperties")
end)
Add("Functions/Reflection/getthreadidentity", function(): Types.Definition
    return require("@finalUNC/Functions/Reflection/getthreadidentity")
end)
Add("Functions/Reflection/isscriptable", function(): Types.Definition
    return require("@finalUNC/Functions/Reflection/isscriptable")
end)
Add("Functions/Reflection/sethiddenproperty", function(): Types.Definition
    return require("@finalUNC/Functions/Reflection/sethiddenproperty")
end)
Add("Functions/Reflection/setscriptable", function(): Types.Definition
    return require("@finalUNC/Functions/Reflection/setscriptable")
end)
Add("Functions/Reflection/setthreadidentity", function(): Types.Definition
    return require("@finalUNC/Functions/Reflection/setthreadidentity")
end)
Add("Functions/Actors/createcommchannel", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/createcommchannel")
end)
Add("Functions/Actors/getactorfromthread", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/getactorfromthread")
end)
Add("Functions/Actors/getactors", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/getactors")
end)
Add("Functions/Actors/getactorstates", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/getactorstates")
end)
Add("Functions/Actors/getactorthreads", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/getactorthreads")
end)
Add("Functions/Actors/getcommchannel", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/getcommchannel")
end)
Add("Functions/Actors/getcurrentactor", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/getcurrentactor")
end)
Add("Functions/Actors/getdeletedactors", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/getdeletedactors")
end)
Add("Functions/Actors/getgamestate", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/getgamestate")
end)
Add("Functions/Actors/getluastate", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/getluastate")
end)
Add("Functions/Actors/isparallel", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/isparallel")
end)
Add("Functions/Actors/LuaStateProxy.new", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/LuaStateProxy.new")
end)
Add("Functions/Actors/on_actor_added", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/on_actor_added")
end)
Add("Functions/Actors/on_actor_state_created", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/on_actor_state_created")
end)
Add("Functions/Actors/runonactor", function(): Types.Definition
    return require("@finalUNC/Functions/Actors/runonactor")
end)
Add("Functions/Miscellaneous/bit", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/bit")
end)
Add("Functions/Miscellaneous/clearqueueonteleport", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/clearqueueonteleport")
end)
Add("Functions/Miscellaneous/get_process_identifier", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/get_process_identifier")
end)
Add("Functions/Miscellaneous/getclipboard", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/getclipboard")
end)
Add("Functions/Miscellaneous/getfflag", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/getfflag")
end)
Add("Functions/Miscellaneous/getfflagtype", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/getfflagtype")
end)
Add("Functions/Miscellaneous/getfpscap", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/getfpscap")
end)
Add("Functions/Miscellaneous/gethwid", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/gethwid")
end)
Add("Functions/Miscellaneous/getteleportqueue", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/getteleportqueue")
end)
Add("Functions/Miscellaneous/identifyexecutor", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/identifyexecutor")
end)
Add("Functions/Miscellaneous/queueonteleport", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/queueonteleport")
end)
Add("Functions/Miscellaneous/setclipboard", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/setclipboard")
end)
Add("Functions/Miscellaneous/setfflag", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/setfflag")
end)
Add("Functions/Miscellaneous/setfpscap", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/setfpscap")
end)
Add("Functions/Miscellaneous/setrbxclipboard", function(): Types.Definition
    return require("@finalUNC/Functions/Miscellaneous/setrbxclipboard")
end)
Add("Functions/Instances/cloneref", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/cloneref")
end)
Add("Functions/Instances/compareinstances", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/compareinstances")
end)
Add("Functions/Instances/fireclickdetector", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/fireclickdetector")
end)
Add("Functions/Instances/fireproximityprompt", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/fireproximityprompt")
end)
Add("Functions/Instances/firetouchinterest", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/firetouchinterest")
end)
Add("Functions/Instances/getcallbackthread", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/getcallbackthread")
end)
Add("Functions/Instances/getcallbackvalue", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/getcallbackvalue")
end)
Add("Functions/Instances/gethui", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/gethui")
end)
Add("Functions/Instances/getinstances", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/getinstances")
end)
Add("Functions/Instances/getnilinstances", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/getnilinstances")
end)
Add("Functions/Instances/getproximitypromptduration", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/getproximitypromptduration")
end)
Add("Functions/Instances/getrendersteppedlist", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/getrendersteppedlist")
end)
Add("Functions/Instances/getsimulationradius", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/getsimulationradius")
end)
Add("Functions/Instances/isnetworkowner", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/isnetworkowner")
end)
Add("Functions/Instances/setproximitypromptduration", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/setproximitypromptduration")
end)
Add("Functions/Instances/setsimulationradius", function(): Types.Definition
    return require("@finalUNC/Functions/Instances/setsimulationradius")
end)
Add("Functions/Cache/cache.invalidate", function(): Types.Definition
    return require("@finalUNC/Functions/Cache/cache.invalidate")
end)
Add("Functions/Cache/cache.iscached", function(): Types.Definition
    return require("@finalUNC/Functions/Cache/cache.iscached")
end)
Add("Functions/Cache/cache.replace", function(): Types.Definition
    return require("@finalUNC/Functions/Cache/cache.replace")
end)
Add("Functions/Cache/getinstancecache", function(): Types.Definition
    return require("@finalUNC/Functions/Cache/getinstancecache")
end)
Add("Functions/Signals/cansignalreplicate", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/cansignalreplicate")
end)
Add("Functions/Signals/cfiresignal", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/cfiresignal")
end)
Add("Functions/Signals/defersignal", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/defersignal")
end)
Add("Functions/Signals/disableconnection", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/disableconnection")
end)
Add("Functions/Signals/enableconnection", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/enableconnection")
end)
Add("Functions/Signals/firesignal", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/firesignal")
end)
Add("Functions/Signals/getallreplicatesignals", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/getallreplicatesignals")
end)
Add("Functions/Signals/getconnection", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/getconnection")
end)
Add("Functions/Signals/getconnectionfunction", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/getconnectionfunction")
end)
Add("Functions/Signals/getconnections", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/getconnections")
end)
Add("Functions/Signals/getconnectionthread", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/getconnectionthread")
end)
Add("Functions/Signals/geteventmember", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/geteventmember")
end)
Add("Functions/Signals/getsignalarguments", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/getsignalarguments")
end)
Add("Functions/Signals/getsignalargumentsinfo", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/getsignalargumentsinfo")
end)
Add("Functions/Signals/getsignalwhitelist", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/getsignalwhitelist")
end)
Add("Functions/Signals/hooksignal", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/hooksignal")
end)
Add("Functions/Signals/isconnectionenabled", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/isconnectionenabled")
end)
Add("Functions/Signals/isgamescriptconnection", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/isgamescriptconnection")
end)
Add("Functions/Signals/isluaconnection", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/isluaconnection")
end)
Add("Functions/Signals/issignalhooked", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/issignalhooked")
end)
Add("Functions/Signals/iswaitingconnection", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/iswaitingconnection")
end)
Add("Functions/Signals/replicatesignal", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/replicatesignal")
end)
Add("Functions/Signals/restoresignal", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/restoresignal")
end)
Add("Functions/Signals/setconnectionenabled", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/setconnectionenabled")
end)
Add("Functions/Signals/Signal.new", function(): Types.Definition
    return require("@finalUNC/Functions/Signals/Signal.new")
end)
Add("Functions/Filesystem/appendfile", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/appendfile")
end)
Add("Functions/Filesystem/appendfileasync", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/appendfileasync")
end)
Add("Functions/Filesystem/delfile", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/delfile")
end)
Add("Functions/Filesystem/delfolder", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/delfolder")
end)
Add("Functions/Filesystem/DirectoryWatcher.new", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/DirectoryWatcher.new")
end)
Add("Functions/Filesystem/dofile", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/dofile")
end)
Add("Functions/Filesystem/getcustomasset", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/getcustomasset")
end)
Add("Functions/Filesystem/getfilesize", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/getfilesize")
end)
Add("Functions/Filesystem/isfile", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/isfile")
end)
Add("Functions/Filesystem/isfolder", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/isfolder")
end)
Add("Functions/Filesystem/listfiles", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/listfiles")
end)
Add("Functions/Filesystem/loadfile", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/loadfile")
end)
Add("Functions/Filesystem/loadfileasync", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/loadfileasync")
end)
Add("Functions/Filesystem/makefolder", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/makefolder")
end)
Add("Functions/Filesystem/movefile", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/movefile")
end)
Add("Functions/Filesystem/openfiledialog", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/openfiledialog")
end)
Add("Functions/Filesystem/openfilesdialog", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/openfilesdialog")
end)
Add("Functions/Filesystem/openfolderdialog", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/openfolderdialog")
end)
Add("Functions/Filesystem/readfile", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/readfile")
end)
Add("Functions/Filesystem/readfileasync", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/readfileasync")
end)
Add("Functions/Filesystem/renamefile", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/renamefile")
end)
Add("Functions/Filesystem/savefiledialog", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/savefiledialog")
end)
Add("Functions/Filesystem/writecustomasset", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/writecustomasset")
end)
Add("Functions/Filesystem/writefile", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/writefile")
end)
Add("Functions/Filesystem/writefileasync", function(): Types.Definition
    return require("@finalUNC/Functions/Filesystem/writefileasync")
end)
Add("Functions/Crypt/crypt.decrypt", function(): Types.Definition
    return require("@finalUNC/Functions/Crypt/crypt.decrypt")
end)
Add("Functions/Crypt/crypt.encrypt", function(): Types.Definition
    return require("@finalUNC/Functions/Crypt/crypt.encrypt")
end)
Add("Functions/Crypt/crypt.generatebytes", function(): Types.Definition
    return require("@finalUNC/Functions/Crypt/crypt.generatebytes")
end)
Add("Functions/Crypt/crypt.generatekey", function(): Types.Definition
    return require("@finalUNC/Functions/Crypt/crypt.generatekey")
end)
Add("Functions/Crypt/crypt.hash", function(): Types.Definition
    return require("@finalUNC/Functions/Crypt/crypt.hash")
end)
Add("Functions/Crypt/crypt.hmac", function(): Types.Definition
    return require("@finalUNC/Functions/Crypt/crypt.hmac")
end)
Add("Functions/Crypt/crypt.random", function(): Types.Definition
    return require("@finalUNC/Functions/Crypt/crypt.random")
end)
Add("Functions/Encoding/base64decode", function(): Types.Definition
    return require("@finalUNC/Functions/Encoding/base64decode")
end)
Add("Functions/Encoding/base64encode", function(): Types.Definition
    return require("@finalUNC/Functions/Encoding/base64encode")
end)
Add("Functions/Encoding/json.decode", function(): Types.Definition
    return require("@finalUNC/Functions/Encoding/json.decode")
end)
Add("Functions/Encoding/json.decodeSafe", function(): Types.Definition
    return require("@finalUNC/Functions/Encoding/json.decodeSafe")
end)
Add("Functions/Encoding/json.encode", function(): Types.Definition
    return require("@finalUNC/Functions/Encoding/json.encode")
end)
Add("Functions/Encoding/json.validate", function(): Types.Definition
    return require("@finalUNC/Functions/Encoding/json.validate")
end)
Add("Functions/Encoding/lz4compress", function(): Types.Definition
    return require("@finalUNC/Functions/Encoding/lz4compress")
end)
Add("Functions/Encoding/lz4decompress", function(): Types.Definition
    return require("@finalUNC/Functions/Encoding/lz4decompress")
end)
Add("Functions/Encoding/zstdcompress", function(): Types.Definition
    return require("@finalUNC/Functions/Encoding/zstdcompress")
end)
Add("Functions/Encoding/zstddecompress", function(): Types.Definition
    return require("@finalUNC/Functions/Encoding/zstddecompress")
end)
Add("Functions/Regex/Regex.Escape", function(): Types.Definition
    return require("@finalUNC/Functions/Regex/Regex.Escape")
end)
Add("Functions/Regex/Regex.new", function(): Types.Definition
    return require("@finalUNC/Functions/Regex/Regex.new")
end)
Add("Functions/Network/game.HttpGet", function(): Types.Definition
    return require("@finalUNC/Functions/Network/game.HttpGet")
end)
Add("Functions/Network/game.HttpPost", function(): Types.Definition
    return require("@finalUNC/Functions/Network/game.HttpPost")
end)
Add("Functions/Network/httpget", function(): Types.Definition
    return require("@finalUNC/Functions/Network/httpget")
end)
Add("Functions/Network/httppost", function(): Types.Definition
    return require("@finalUNC/Functions/Network/httppost")
end)
Add("Functions/Network/request", function(): Types.Definition
    return require("@finalUNC/Functions/Network/request")
end)
Add("Functions/Network/WebSocket.connect", function(): Types.Definition
    return require("@finalUNC/Functions/Network/WebSocket.connect")
end)
Add("Functions/RakNet/raknet.addreceivehook", function(): Types.Definition
    return require("@finalUNC/Functions/RakNet/raknet.addreceivehook")
end)
Add("Functions/RakNet/raknet.addsendhook", function(): Types.Definition
    return require("@finalUNC/Functions/RakNet/raknet.addsendhook")
end)
Add("Functions/RakNet/raknet.is_enabled", function(): Types.Definition
    return require("@finalUNC/Functions/RakNet/raknet.is_enabled")
end)
Add("Functions/RakNet/RakNet.OnPacketReceive", function(): Types.Definition
    return require("@finalUNC/Functions/RakNet/RakNet.OnPacketReceive")
end)
Add("Functions/RakNet/RakNet.OnPacketSend", function(): Types.Definition
    return require("@finalUNC/Functions/RakNet/RakNet.OnPacketSend")
end)
Add("Functions/RakNet/raknet.receive", function(): Types.Definition
    return require("@finalUNC/Functions/RakNet/raknet.receive")
end)
Add("Functions/RakNet/raknet.removereceivehook", function(): Types.Definition
    return require("@finalUNC/Functions/RakNet/raknet.removereceivehook")
end)
Add("Functions/RakNet/raknet.removesendhook", function(): Types.Definition
    return require("@finalUNC/Functions/RakNet/raknet.removesendhook")
end)
Add("Functions/RakNet/raknet.send", function(): Types.Definition
    return require("@finalUNC/Functions/RakNet/raknet.send")
end)
Add("Functions/Input/iskeydown", function(): Types.Definition
    return require("@finalUNC/Functions/Input/iskeydown")
end)
Add("Functions/Input/iskeytoggled", function(): Types.Definition
    return require("@finalUNC/Functions/Input/iskeytoggled")
end)
Add("Functions/Input/isrbxactive", function(): Types.Definition
    return require("@finalUNC/Functions/Input/isrbxactive")
end)
Add("Functions/Input/keyclick", function(): Types.Definition
    return require("@finalUNC/Functions/Input/keyclick")
end)
Add("Functions/Input/keypress", function(): Types.Definition
    return require("@finalUNC/Functions/Input/keypress")
end)
Add("Functions/Input/keyrelease", function(): Types.Definition
    return require("@finalUNC/Functions/Input/keyrelease")
end)
Add("Functions/Input/mouse1click", function(): Types.Definition
    return require("@finalUNC/Functions/Input/mouse1click")
end)
Add("Functions/Input/mouse1press", function(): Types.Definition
    return require("@finalUNC/Functions/Input/mouse1press")
end)
Add("Functions/Input/mouse1release", function(): Types.Definition
    return require("@finalUNC/Functions/Input/mouse1release")
end)
Add("Functions/Input/mouse2click", function(): Types.Definition
    return require("@finalUNC/Functions/Input/mouse2click")
end)
Add("Functions/Input/mouse2press", function(): Types.Definition
    return require("@finalUNC/Functions/Input/mouse2press")
end)
Add("Functions/Input/mouse2release", function(): Types.Definition
    return require("@finalUNC/Functions/Input/mouse2release")
end)
Add("Functions/Input/mousemoveabs", function(): Types.Definition
    return require("@finalUNC/Functions/Input/mousemoveabs")
end)
Add("Functions/Input/mousemoverel", function(): Types.Definition
    return require("@finalUNC/Functions/Input/mousemoverel")
end)
Add("Functions/Input/mousescroll", function(): Types.Definition
    return require("@finalUNC/Functions/Input/mousescroll")
end)
Add("Functions/Drawing/cleardrawcache", function(): Types.Definition
    return require("@finalUNC/Functions/Drawing/cleardrawcache")
end)
Add("Functions/Drawing/DrawFont.Register", function(): Types.Definition
    return require("@finalUNC/Functions/Drawing/DrawFont.Register")
end)
Add("Functions/Drawing/Drawing.Fonts", function(): Types.Definition
    return require("@finalUNC/Functions/Drawing/Drawing.Fonts")
end)
Add("Functions/Drawing/Drawing.new", function(): Types.Definition
    return require("@finalUNC/Functions/Drawing/Drawing.new")
end)
Add("Functions/Drawing/DrawingImmediate.GetPaint", function(): Types.Definition
    return require("@finalUNC/Functions/Drawing/DrawingImmediate.GetPaint")
end)
Add("Functions/Drawing/getrenderproperty", function(): Types.Definition
    return require("@finalUNC/Functions/Drawing/getrenderproperty")
end)
Add("Functions/Drawing/isrenderobj", function(): Types.Definition
    return require("@finalUNC/Functions/Drawing/isrenderobj")
end)
Add("Functions/Drawing/setrenderproperty", function(): Types.Definition
    return require("@finalUNC/Functions/Drawing/setrenderproperty")
end)
Add("Functions/Console/printconsole", function(): Types.Definition
    return require("@finalUNC/Functions/Console/printconsole")
end)
Add("Functions/Console/rconsoleclear", function(): Types.Definition
    return require("@finalUNC/Functions/Console/rconsoleclear")
end)
Add("Functions/Console/rconsolecreate", function(): Types.Definition
    return require("@finalUNC/Functions/Console/rconsolecreate")
end)
Add("Functions/Console/rconsoledestroy", function(): Types.Definition
    return require("@finalUNC/Functions/Console/rconsoledestroy")
end)
Add("Functions/Console/rconsoleerr", function(): Types.Definition
    return require("@finalUNC/Functions/Console/rconsoleerr")
end)
Add("Functions/Console/rconsolehidden", function(): Types.Definition
    return require("@finalUNC/Functions/Console/rconsolehidden")
end)
Add("Functions/Console/rconsolehide", function(): Types.Definition
    return require("@finalUNC/Functions/Console/rconsolehide")
end)
Add("Functions/Console/rconsoleinfo", function(): Types.Definition
    return require("@finalUNC/Functions/Console/rconsoleinfo")
end)
Add("Functions/Console/rconsoleinput", function(): Types.Definition
    return require("@finalUNC/Functions/Console/rconsoleinput")
end)
Add("Functions/Console/rconsoleprint", function(): Types.Definition
    return require("@finalUNC/Functions/Console/rconsoleprint")
end)
Add("Functions/Console/rconsolesettitle", function(): Types.Definition
    return require("@finalUNC/Functions/Console/rconsolesettitle")
end)
Add("Functions/Console/rconsoletoggle", function(): Types.Definition
    return require("@finalUNC/Functions/Console/rconsoletoggle")
end)
Add("Functions/Console/rconsoletop", function(): Types.Definition
    return require("@finalUNC/Functions/Console/rconsoletop")
end)
Add("Functions/Console/rconsolewarn", function(): Types.Definition
    return require("@finalUNC/Functions/Console/rconsolewarn")
end)
Add("Functions/Interface/messagebox", function(): Types.Definition
    return require("@finalUNC/Functions/Interface/messagebox")
end)
Add("Functions/Interface/MessageBox.new", function(): Types.Definition
    return require("@finalUNC/Functions/Interface/MessageBox.new")
end)
Add("Functions/Compatibility/Common-other-names-exist", function(): Types.Definition
    return require("@finalUNC/Functions/Compatibility/Common-other-names-exist")
end)
Add("Functions/Compatibility/Fallback-names-do-the-same-work", function(): Types.Definition
    return require("@finalUNC/Functions/Compatibility/Fallback-names-do-the-same-work")
end)
Add("Functions/Compatibility/Hub-start-code-works", function(): Types.Definition
    return require("@finalUNC/Functions/Compatibility/Hub-start-code-works")
end)
Add("Functions/Compatibility/Roblox-libraries-stay-complete", function(): Types.Definition
    return require("@finalUNC/Functions/Compatibility/Roblox-libraries-stay-complete")
end)
Add("Functions/Compatibility/The-syn-table-is-complete", function(): Types.Definition
    return require("@finalUNC/Functions/Compatibility/The-syn-table-is-complete")
end)
Add("Functions/Compatibility/Threads-and-signals-keep-their-rights", function(): Types.Definition
    return require("@finalUNC/Functions/Compatibility/Threads-and-signals-keep-their-rights")
end)
Add("Functions/Security/Account-changes-are-blocked", function(): Types.Definition
    return require("@finalUNC/Functions/Security/Account-changes-are-blocked")
end)
Add("Functions/Security/Account-data-stays-private", function(): Types.Definition
    return require("@finalUNC/Functions/Security/Account-data-stays-private")
end)
Add("Functions/Security/Blocks-work-everywhere", function(): Types.Definition
    return require("@finalUNC/Functions/Security/Blocks-work-everywhere")
end)
Add("Functions/Security/Game-scripts-stay-limited", function(): Types.Definition
    return require("@finalUNC/Functions/Security/Game-scripts-stay-limited")
end)
Add("Functions/Security/Local-files-stay-private", function(): Types.Definition
    return require("@finalUNC/Functions/Security/Local-files-stay-private")
end)
Add("Functions/Security/Outside-programs-stay-closed", function(): Types.Definition
    return require("@finalUNC/Functions/Security/Outside-programs-stay-closed")
end)
Add("Functions/Security/Program-files-are-refused", function(): Types.Definition
    return require("@finalUNC/Functions/Security/Program-files-are-refused")
end)
Add("Functions/Security/Purchases-need-approval", function(): Types.Definition
    return require("@finalUNC/Functions/Security/Purchases-need-approval")
end)
Add("Functions/Security/Raw-bytecode-is-refused", function(): Types.Definition
    return require("@finalUNC/Functions/Security/Raw-bytecode-is-refused")
end)
Add("Functions/Security/Signed-in-requests-are-blocked", function(): Types.Definition
    return require("@finalUNC/Functions/Security/Signed-in-requests-are-blocked")
end)
Add("Functions/Vulnerabilities/Absolute-paths-stay-closed", function(): Types.Definition
    return require("@finalUNC/Functions/Vulnerabilities/Absolute-paths-stay-closed")
end)
Add("Functions/Vulnerabilities/Custom-assets-stay-in-the-workspace", function(): Types.Definition
    return require("@finalUNC/Functions/Vulnerabilities/Custom-assets-stay-in-the-workspace")
end)
Add("Functions/Vulnerabilities/Device-paths-stay-closed", function(): Types.Definition
    return require("@finalUNC/Functions/Vulnerabilities/Device-paths-stay-closed")
end)
Add("Functions/Vulnerabilities/Disguised-files-are-refused", function(): Types.Definition
    return require("@finalUNC/Functions/Vulnerabilities/Disguised-files-are-refused")
end)
Add("Functions/Vulnerabilities/File-loaders-refuse-bytecode", function(): Types.Definition
    return require("@finalUNC/Functions/Vulnerabilities/File-loaders-refuse-bytecode")
end)
Add("Functions/Vulnerabilities/Game-globals-stay-separate", function(): Types.Definition
    return require("@finalUNC/Functions/Vulnerabilities/Game-globals-stay-separate")
end)
Add("Functions/Vulnerabilities/Identity-stays-with-its-thread", function(): Types.Definition
    return require("@finalUNC/Functions/Vulnerabilities/Identity-stays-with-its-thread")
end)
Add("Functions/Vulnerabilities/Outside-files-stay-unknown", function(): Types.Definition
    return require("@finalUNC/Functions/Vulnerabilities/Outside-files-stay-unknown")
end)
Add("Functions/Vulnerabilities/Parent-paths-stay-closed", function(): Types.Definition
    return require("@finalUNC/Functions/Vulnerabilities/Parent-paths-stay-closed")
end)
Add("Functions/Vulnerabilities/Private-paths-stay-hidden", function(): Types.Definition
    return require("@finalUNC/Functions/Vulnerabilities/Private-paths-stay-hidden")
end)
Add("Functions/Vulnerabilities/Rewritten-paths-stay-closed", function(): Types.Definition
    return require("@finalUNC/Functions/Vulnerabilities/Rewritten-paths-stay-closed")
end)
Add("Functions/Vulnerabilities/Web-requests-stay-on-the-web", function(): Types.Definition
    return require("@finalUNC/Functions/Vulnerabilities/Web-requests-stay-on-the-web")
end)

if #Broken > 0 then
    warn(`finalUNC could not load {#Broken} of its functions, starting with {Broken[1]}: {tostring(Reason)}`)
end

return Definitions
