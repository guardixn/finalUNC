# Documentation

Every function that finalUNC tests has its own page: how to call it, an example that runs, how to build it, and each check with its fix. That is 320 pages and 2439 checks.

| Start here | |
| --- | --- |
| [Guide](Guide.md) | Run the test, read a result, fix a failure, use the AI prompt |
| [Settings](Settings.md) | Every option, and a snippet for each common case |
| [Writing checks](Writing-checks.md) | The format of a check, the `Test` object and the helpers |

## I want to...

| Goal | Functions |
| --- | --- |
| Change what a function does | [hookfunction](Closures/hookfunction.md), [newcclosure](Closures/newcclosure.md), [restorefunction](Closures/restorefunction.md) |
| See or change calls of the game, such as `:FireServer()` | [hookmetamethod](Closures/hookmetamethod.md), [getnamecallmethod](Metatable/getnamecallmethod.md), [checkcaller](Closures/checkcaller.md) |
| Find a function or a table in memory | [filtergc](Environment/filtergc.md), [getgc](Environment/getgc.md) |
| Read or change the inside of a function | [debug.getupvalues](Debug/debug.getupvalues.md), [debug.setupvalue](Debug/debug.setupvalue.md), [debug.getconstants](Debug/debug.getconstants.md), [debug.getprotos](Debug/debug.getprotos.md) |
| Read the code of a script | [decompile](Scripts/decompile.md), [getscriptbytecode](Scripts/getscriptbytecode.md), [getscriptclosure](Scripts/getscriptclosure.md) |
| Read the globals of a script | [getsenv](Environment/getsenv.md), [getrenv](Environment/getrenv.md), [getgenv](Environment/getgenv.md) |
| Save and load files | [writefile](Filesystem/writefile.md), [readfile](Filesystem/readfile.md), [listfiles](Filesystem/listfiles.md), [makefolder](Filesystem/makefolder.md) |
| Show my own image or sound | [getcustomasset](Filesystem/getcustomasset.md) |
| Send a web request or open a socket | [request](Network/request.md), [WebSocket.connect](Network/WebSocket.connect.md) |
| Fire an event or press a prompt | [firesignal](Signals/firesignal.md), [fireproximityprompt](Instances/fireproximityprompt.md), [fireclickdetector](Instances/fireclickdetector.md), [firetouchinterest](Instances/firetouchinterest.md) |
| Look at the connections of a signal | [getconnections](Signals/getconnections.md) |
| Read hidden properties | [gethiddenproperty](Reflection/gethiddenproperty.md), [setscriptable](Reflection/setscriptable.md) |
| Hide my interface from the game | [gethui](Instances/gethui.md), [cloneref](Instances/cloneref.md) |
| Draw on the screen | [Drawing.new](Drawing/Drawing.new.md) |
| Run code after a teleport | [queueonteleport](Miscellaneous/queueonteleport.md) |
| Protect the user | [Security](#security), [Vulnerabilities](#vulnerabilities) |

## All functions

| Tier | Meaning |
| --- | --- |
| Standard | sUNC or UNC documents it |
| Extended | No standard describes it, but at least half of the executors that we compared have it |
| Optional | Fewer executors have it. finalUNC tests it when it is there, and it never changes the score |
| Security | A protection of the user, with its own score |

- **Closures and debug**: [Closures](#closures) (39), [Debug](#debug) (21), [Metatable](#metatable) (13), [Threads](#threads) (9)
- **Environment and scripts**: [Environment](#environment) (9), [Scripts](#scripts) (21), [Reflection](#reflection) (9), [Actors](#actors) (15), [Miscellaneous](#miscellaneous) (15)
- **Instances and signals**: [Instances](#instances) (16), [Cache](#cache) (4), [Signals](#signals) (25)
- **Files and data**: [Filesystem](#filesystem) (24), [Crypt](#crypt) (7), [Encoding](#encoding) (10), [Regex](#regex) (2)
- **Network and input**: [Network](#network) (6), [RakNet](#raknet) (9), [Input](#input) (15)
- **Drawing and windows**: [Drawing](#drawing) (8), [Console](#console) (14), [Interface](#interface) (2)
- **Compatibility and security**: [Compatibility](#compatibility) (5), [Security](#security) (10), [Vulnerabilities](#vulnerabilities) (12)

## Closures and debug

### Closures

| Name | Tier | What it does |
| --- | --- | --- |
| [AllFilter.new](Closures/AllFilter.new.md) | Optional | Makes a call filter that matches when every filter in a list matches |
| [AnyFilter.new](Closures/AnyFilter.new.md) | Optional | Makes a call filter that matches when at least one filter in a list matches |
| [ArgCountFilter.new](Closures/ArgCountFilter.new.md) | Optional | Makes a call filter that matches when a call has an exact number of arguments |
| [ArgumentFilter.new](Closures/ArgumentFilter.new.md) | Optional | Makes a call filter that matches when one argument is equal to a value |
| [CallerFilter.new](Closures/CallerFilter.new.md) | Optional | Makes a call filter that matches calls of the executor, or calls of the game |
| [checkcaller](Closures/checkcaller.md) | Standard | Tells whether the current code runs on an executor thread, so a hook can separate your calls from game calls |
| [clonefunction](Closures/clonefunction.md) | Standard | Makes a separate copy of a function, so a hook on one does not change the other |
| [comparefunctions](Closures/comparefunctions.md) | Optional | Tells whether two functions have the same code and the same captured values |
| [Environments stay hidden](Closures/Environments-stay-hidden.md) | Extended | Checks that getfenv and setfenv do not open the private environment of the executor |
| [getfilter](Closures/getfilter.md) | Optional | Makes a function that sends each call to one of two functions, as a call filter decides |
| [getfunctionbytecode](Closures/getfunctionbytecode.md) | Extended | Returns the Luau bytecode of a function as a binary string |
| [getfunctionhash](Closures/getfunctionhash.md) | Standard | Returns a SHA-384 hash of the instructions and the constants of a Luau function, as hex text |
| [getfunctionreferences](Closures/getfunctionreferences.md) | Optional | Returns every living table, function and thread that holds a function |
| [getobjectreferences](Closures/getobjectreferences.md) | Optional | Returns every living table, function and thread that holds an object |
| [hookfunction](Closures/hookfunction.md) | Standard | Replaces the behavior of a function for every caller, and returns a function that still runs the old behavior |
| [hookmetamethod](Closures/hookmetamethod.md) | Standard | Replaces a metamethod of an object, and returns a function that still runs the original metamethod |
| [hookproto](Closures/hookproto.md) | Optional | Replaces the code of a nested Luau function, for every closure that is made from it |
| [InstanceTypeFilter.new](Closures/InstanceTypeFilter.new.md) | Optional | Makes a call filter that matches when one argument is an Instance of a given class |
| [iscclosure](Closures/iscclosure.md) | Standard | Tells whether a function is native code |
| [isexecutorclosure](Closures/isexecutorclosure.md) | Standard | Tells whether the executor or one of its scripts made the function |
| [isfunctionhooked](Closures/isfunctionhooked.md) | Extended | Tells whether a function has a hook at this moment |
| [islclosure](Closures/islclosure.md) | Standard | Tells whether a function is Luau code |
| [isnewcclosure](Closures/isnewcclosure.md) | Extended | Tells whether newcclosure made the function |
| [isprotohooked](Closures/isprotohooked.md) | Optional | Tells if the code of a nested function is replaced by hookproto |
| [isstackhidden](Closures/isstackhidden.md) | Optional | Tells whether setstackhidden hides a function |
| [isunhookable](Closures/isunhookable.md) | Optional | Tells whether makeunhookable protects a function from hooks |
| [loadstring](Closures/loadstring.md) | Standard | Compiles Luau source text into a function, or returns nil and the error message |
| [makeunhookable](Closures/makeunhookable.md) | Optional | Protects a function, so that hookfunction cannot replace it |
| [NamecallFilter.new](Closures/NamecallFilter.new.md) | Optional | Makes a call filter that matches when a method with a given name is called |
| [newcclosure](Closures/newcclosure.md) | Standard | Wraps a Luau function in a C closure that behaves the same |
| [newlclosure](Closures/newlclosure.md) | Extended | Wraps any function in a new Luau closure that calls it |
| [NotFilter.new](Closures/NotFilter.new.md) | Optional | Makes a call filter that matches when another filter does not match |
| [restorefunction](Closures/restorefunction.md) | Standard | Removes every hook from a function, so it runs its first original code again |
| [restoreproto](Closures/restoreproto.md) | Optional | Puts back the original code of a nested function that hookproto changed |
| [setstackhidden](Closures/setstackhidden.md) | Extended | Hides a function from the call stack, so stack functions skip it |
| [trampoline_call](Closures/trampoline_call.md) | Optional | Calls a function with a fake call stack and a chosen thread context |
| [TypeFilter.new](Closures/TypeFilter.new.md) | Optional | Makes a call filter that matches when one argument has a given type |
| [UserdataTypeFilter.new](Closures/UserdataTypeFilter.new.md) | Optional | Makes a call filter that matches when one argument is a userdata of the same kind as an example |
| [wrapclosure](Closures/wrapclosure.md) | Optional | Wraps a function in a new function of the same type, C for C and Luau for Luau |

### Debug

| Name | Tier | What it does |
| --- | --- | --- |
| [debug.getcallstack](Debug/debug.getcallstack.md) | Extended | Returns the functions that run now, from the inner one to the outer one |
| [debug.getconstant](Debug/debug.getconstant.md) | Standard | Returns one constant of a Luau function |
| [debug.getconstants](Debug/debug.getconstants.md) | Standard | Returns the constants of a Luau function by index |
| [debug.getinfo](Debug/debug.getinfo.md) | Standard | Returns a table of facts about a function or about a level of the call stack |
| [debug.getproto](Debug/debug.getproto.md) | Standard | Returns a function that is defined inside another function |
| [debug.getprotos](Debug/debug.getprotos.md) | Standard | Returns all functions that are defined directly inside a function |
| [debug.getsafeenv](Debug/debug.getsafeenv.md) | Optional | Tells if Luau may use its fast access to globals for an environment table |
| [debug.getstack](Debug/debug.getstack.md) | Standard | Reads the local values of a function that runs now |
| [debug.getupvalue](Debug/debug.getupvalue.md) | Standard | Returns one captured variable of a Luau function |
| [debug.getupvalues](Debug/debug.getupvalues.md) | Standard | Returns all captured variables of a Luau function by index |
| [debug.info](Debug/debug.info.md) | Standard | Returns facts about a function or about a level of the call stack |
| [debug.isvalidlevel](Debug/debug.isvalidlevel.md) | Extended | Tells if a level of the call stack exists |
| [debug](Debug/debug.md) | Standard | The debug library that scripts see. It must keep each function that Roblox has in it |
| [debug.setconstant](Debug/debug.setconstant.md) | Standard | Replaces one constant of a Luau function |
| [debug.setinfo](Debug/debug.setinfo.md) | Optional | Changes the debug facts of a Luau function, such as its name and its source |
| [debug.setname](Debug/debug.setname.md) | Optional | Changes the name of a Luau function |
| [debug.setproto](Debug/debug.setproto.md) | Optional | Replaces a function that is defined inside another function |
| [debug.setsafeenv](Debug/debug.setsafeenv.md) | Optional | Turns the fast access to globals on or off for an environment table |
| [debug.setstack](Debug/debug.setstack.md) | Standard | Changes a local value of a function that runs now |
| [debug.setupvalue](Debug/debug.setupvalue.md) | Standard | Replaces one captured variable of a Luau function |
| [getreg](Debug/getreg.md) | Standard | Returns the registry table of the Luau VM |

### Metatable

| Name | Tier | What it does |
| --- | --- | --- |
| [getmetafield](Metatable/getmetafield.md) | Optional | Reads one field of the metatable of a value, even when a __metatable field locks it |
| [getnamecallmethod](Metatable/getnamecallmethod.md) | Standard | Returns the name of the method that called the __namecall metamethod |
| [getrawmetatable](Metatable/getrawmetatable.md) | Standard | Returns the real metatable of a value, even when a __metatable field locks it |
| [hasmetafield](Metatable/hasmetafield.md) | Optional | Says whether the metatable of a value has a field |
| [hasmetatable](Metatable/hasmetatable.md) | Optional | Says whether a value has a metatable |
| [isprotected](Metatable/isprotected.md) | Optional | Says whether a table has a metatable that is locked with a __metatable field |
| [isreadonly](Metatable/isreadonly.md) | Standard | Says whether a table is read-only |
| [iswritable](Metatable/iswritable.md) | Optional | Says whether a table can be changed |
| [makereadonly](Metatable/makereadonly.md) | Extended | Makes a table read-only |
| [makewritable](Metatable/makewritable.md) | Extended | Makes a read-only table writable again |
| [setnamecallmethod](Metatable/setnamecallmethod.md) | Extended | Changes the method name of the current __namecall call |
| [setrawmetatable](Metatable/setrawmetatable.md) | Standard | Replaces the metatable of a value, even when a __metatable field locks it |
| [setreadonly](Metatable/setreadonly.md) | Standard | Makes a table read-only or makes it writable again |

### Threads

| Name | Tier | What it does |
| --- | --- | --- |
| [getallthreads](Threads/getallthreads.md) | Optional | Returns every Luau thread that is alive in the current Lua state |
| [isexecutorthread](Threads/isexecutorthread.md) | Optional | Tells if a thread belongs to the executor and not to a script of the game |
| [oth.get_original_thread](Threads/oth.get_original_thread.md) | Extended | Inside a hook from oth.hook, returns the thread that called the hooked function |
| [oth.get_root_callback](Threads/oth.get_root_callback.md) | Extended | Inside a hook from oth.hook, returns a function that runs the unhooked original |
| [oth.hook](Threads/oth.hook.md) | Extended | Hooks a C function so that the hook runs on its own thread and not on the thread of the caller |
| [oth.is_hook_thread](Threads/oth.is_hook_thread.md) | Extended | Tells if the current thread runs a hook from oth.hook |
| [oth.is_hooked](Threads/oth.is_hooked.md) | Optional | Tells whether a function has a hook from oth.hook |
| [oth.unhook](Threads/oth.unhook.md) | Extended | Removes a hook that oth.hook made |
| [runonthread](Threads/runonthread.md) | Optional | Compiles source text and runs it in the Lua state and the context of a given thread |

[Back to the top](#documentation)

## Environment and scripts

### Environment

| Name | Tier | What it does |
| --- | --- | --- |
| [filtergc](Environment/filtergc.md) | Standard | Searches the live Luau heap for functions or tables that match each given condition |
| [getgc](Environment/getgc.md) | Standard | Returns a list of the live objects that the Luau garbage collector tracks |
| [getgenv](Environment/getgenv.md) | Standard | Returns the global table that all scripts and threads of the executor share |
| [getmenv](Environment/getmenv.md) | Optional | Returns the global table of one loaded ModuleScript |
| [getoriginalenv](Environment/getoriginalenv.md) | Optional | Returns the globals without the hooks that scripts installed later |
| [getrenv](Environment/getrenv.md) | Standard | Returns the global table that the scripts of the game inherit from |
| [getscriptglobals](Environment/getscriptglobals.md) | Optional | Returns a new table with the _G and shared of the current global environment |
| [getsenv](Environment/getsenv.md) | Standard | Returns the global table of one running script |
| [gettenv](Environment/gettenv.md) | Extended | Returns the global table of one thread |

### Scripts

| Name | Tier | What it does |
| --- | --- | --- |
| [decompile](Scripts/decompile.md) | Extended | Rebuilds readable Luau source from the bytecode of a script |
| [DecompilerFormatter.new](Scripts/DecompilerFormatter.new.md) | Optional | Makes an object with the current format settings for decompile |
| [DecompilerOptions.new](Scripts/DecompilerOptions.new.md) | Optional | Makes an object with the current settings for decompile |
| [disassemble](Scripts/disassemble.md) | Optional | Lists the bytecode instructions of a Luau function as text |
| [game.GetObjects](Scripts/game.GetObjects.md) | Extended | Loads a model from a content ID and returns its instances in a table |
| [getcallingscript](Scripts/getcallingscript.md) | Standard | Returns the game script whose code runs now, for use inside hooks |
| [getloadedmodules](Scripts/getloadedmodules.md) | Standard | Returns every ModuleScript whose code ran to its end through require |
| [getmodules](Scripts/getmodules.md) | Optional | Returns every ModuleScript that the client has, required or not |
| [getrunningscripts](Scripts/getrunningscripts.md) | Standard | Returns the scripts that run now in the global state of the caller |
| [getscriptbytecode](Scripts/getscriptbytecode.md) | Standard | Returns the compiled bytecode of a script as a binary string |
| [getscriptclosure](Scripts/getscriptclosure.md) | Standard | Makes a new Luau function from the bytecode of a script, without running it |
| [getscriptfromthread](Scripts/getscriptfromthread.md) | Standard | Returns the script that a thread belongs to |
| [getscripthash](Scripts/getscripthash.md) | Standard | Returns the SHA-384 hash of the bytecode of a script in hexadecimal |
| [getscripts](Scripts/getscripts.md) | Standard | Returns every LocalScript, Script and ModuleScript that the client has |
| [getscriptthread](Scripts/getscriptthread.md) | Extended | Returns the live thread that a running script uses |
| [iscorescript](Scripts/iscorescript.md) | Optional | Says if a script belongs to Roblox and not to the game |
| [ismoduleloaded](Scripts/ismoduleloaded.md) | Optional | Says if a ModuleScript ran through require |
| [require](Scripts/require.md) | Extended | Runs a ModuleScript once and returns its value, from executor code |
| [saveinstance](Scripts/saveinstance.md) | Extended | Writes an instance and its descendants to a Roblox model file in the workspace folder |
| [SaveInstanceOptions.new](Scripts/SaveInstanceOptions.new.md) | Optional | Makes an object with the default settings for saveinstance |
| [saveplace](Scripts/saveplace.md) | Optional | Writes the complete place to a Roblox place file in the workspace folder |

### Reflection

| Name | Tier | What it does |
| --- | --- | --- |
| [getbspval](Reflection/getbspval.md) | Optional | Returns the bytes of a BinaryString property |
| [gethiddenproperties](Reflection/gethiddenproperties.md) | Optional | Returns all hidden properties of an Instance with their current values |
| [gethiddenproperty](Reflection/gethiddenproperty.md) | Standard | Reads any property, also one that Luau cannot index, and says whether it was hidden |
| [getproperties](Reflection/getproperties.md) | Extended | Returns the readable properties of an Instance with their current values |
| [getthreadidentity](Reflection/getthreadidentity.md) | Standard | Returns the identity number of the running thread |
| [isscriptable](Reflection/isscriptable.md) | Standard | Says whether Luau can index a property, which means that it does not have the NotScriptable tag |
| [sethiddenproperty](Reflection/sethiddenproperty.md) | Standard | Writes any property, also one that Luau cannot index, and says whether it was hidden |
| [setscriptable](Reflection/setscriptable.md) | Standard | Makes a property available or unavailable to normal indexing |
| [setthreadidentity](Reflection/setthreadidentity.md) | Standard | Sets the identity of the running thread and the capabilities that belong to it |

### Actors

| Name | Tier | What it does |
| --- | --- | --- |
| [createcommchannel](Actors/createcommchannel.md) | Extended | Makes a channel that carries values from an Actor to the main state |
| [getactorfromthread](Actors/getactorfromthread.md) | Optional | Returns the Actor that a thread runs in, or nil |
| [getactors](Actors/getactors.md) | Extended | Returns the active Actors, so that you can run code in them |
| [getactorstates](Actors/getactorstates.md) | Optional | Returns one state object for each active Actor state |
| [getactorthreads](Actors/getactorthreads.md) | Optional | Returns one handle for each Actor state, for use with runonthread |
| [getcommchannel](Actors/getcommchannel.md) | Extended | Finds a channel by its id, from any state, so that code can fire it |
| [getcurrentactor](Actors/getcurrentactor.md) | Optional | Returns the Actor that the current code runs in, or nil on the main state |
| [getdeletedactors](Actors/getdeletedactors.md) | Optional | Returns the Actors that are gone from the game but still have a Luau state |
| [getgamestate](Actors/getgamestate.md) | Optional | Returns the state object of the main Luau state, from any state |
| [getluastate](Actors/getluastate.md) | Optional | Returns the state object of an Actor, of a script, or of the current code |
| [isparallel](Actors/isparallel.md) | Extended | Tells if the current code runs in a parallel phase |
| [LuaStateProxy.new](Actors/LuaStateProxy.new.md) | Optional | Returns a state object for the Luau state that runs the code |
| [on_actor_added](Actors/on_actor_added.md) | Optional | An event that passes each new Actor when its Luau state is ready |
| [on_actor_state_created](Actors/on_actor_state_created.md) | Optional | A signal that passes the Actor when a new Actor state appears |
| [runonactor](Actors/runonactor.md) | Extended | Runs Luau source in the Luau state of an Actor, with extra values as its arguments |

### Miscellaneous

| Name | Tier | What it does |
| --- | --- | --- |
| [bit](Miscellaneous/bit.md) | Optional | A table of functions for 32-bit integers, for scripts from LuaJIT and Synapse X |
| [clearqueueonteleport](Miscellaneous/clearqueueonteleport.md) | Extended | Removes all code that waits for the next teleport |
| [get_process_identifier](Miscellaneous/get_process_identifier.md) | Optional | Returns the process id that the operating system gave to the game |
| [getclipboard](Miscellaneous/getclipboard.md) | Optional | Returns the text that is on the clipboard of the computer |
| [getfflag](Miscellaneous/getfflag.md) | Extended | Reads the value of a Roblox fast flag |
| [getfflagtype](Miscellaneous/getfflagtype.md) | Optional | Returns the type of a Roblox fast flag as a text |
| [getfpscap](Miscellaneous/getfpscap.md) | Extended | Returns the frame rate cap that is set now |
| [gethwid](Miscellaneous/gethwid.md) | Extended | Returns a private text that identifies this computer or this user |
| [getteleportqueue](Miscellaneous/getteleportqueue.md) | Optional | Returns a list of the code that waits for the next teleport |
| [identifyexecutor](Miscellaneous/identifyexecutor.md) | Standard | Returns the name and the version of the executor |
| [queueonteleport](Miscellaneous/queueonteleport.md) | Standard | Stores Luau code that runs after the next teleport |
| [setclipboard](Miscellaneous/setclipboard.md) | Standard | Puts a text on the clipboard of the computer |
| [setfflag](Miscellaneous/setfflag.md) | Extended | Changes the value of a Roblox fast flag until the game closes |
| [setfpscap](Miscellaneous/setfpscap.md) | Standard | Sets the highest number of frames per second for the game |
| [setrbxclipboard](Miscellaneous/setrbxclipboard.md) | Extended | Puts a Roblox model on the clipboard, so that the user can paste it in Roblox Studio |

[Back to the top](#documentation)

## Instances and signals

### Instances

| Name | Tier | What it does |
| --- | --- | --- |
| [cloneref](Instances/cloneref.md) | Standard | Makes a second reference to the same Instance that is not equal to the first one |
| [compareinstances](Instances/compareinstances.md) | Standard | Tells if two references point to the same Instance |
| [fireclickdetector](Instances/fireclickdetector.md) | Standard | Fires an event of a ClickDetector as if the local player clicked it or moved the mouse over it |
| [fireproximityprompt](Instances/fireproximityprompt.md) | Standard | Triggers a ProximityPrompt immediately, with no hold time and no distance check |
| [firetouchinterest](Instances/firetouchinterest.md) | Standard | Starts or ends a touch between two parts with no physical contact |
| [getcallbackthread](Instances/getcallbackthread.md) | Optional | Returns the thread that owns the function of a callback property, such as OnInvoke |
| [getcallbackvalue](Instances/getcallbackvalue.md) | Standard | Reads the function that is assigned to a write-only callback property, such as OnInvoke |
| [gethui](Instances/gethui.md) | Standard | Returns a container for GUI objects that game scripts cannot find easily |
| [getinstances](Instances/getinstances.md) | Standard | Returns a list of all Instances that Luau has a reference to, with Instances outside of the game tree |
| [getnilinstances](Instances/getnilinstances.md) | Standard | Returns a list of the Instances that Luau has a reference to and that are not in the game tree |
| [getproximitypromptduration](Instances/getproximitypromptduration.md) | Optional | Reads the HoldDuration of a ProximityPrompt |
| [getrendersteppedlist](Instances/getrendersteppedlist.md) | Extended | Returns the functions that are bound with RunService:BindToRenderStep |
| [getsimulationradius](Instances/getsimulationradius.md) | Optional | Returns the physics simulation radius of the local player |
| [isnetworkowner](Instances/isnetworkowner.md) | Extended | Tells if this client simulates the physics of a part |
| [setproximitypromptduration](Instances/setproximitypromptduration.md) | Optional | Writes the HoldDuration of a ProximityPrompt |
| [setsimulationradius](Instances/setsimulationradius.md) | Extended | Asks for a new physics simulation radius for the local player. Some executors keep only the name |

### Cache

| Name | Tier | What it does |
| --- | --- | --- |
| [cache.invalidate](Cache/cache.invalidate.md) | Standard | Removes an Instance from the instance cache, so the next lookup makes a new reference |
| [cache.iscached](Cache/cache.iscached.md) | Standard | Tells if an Instance is in the instance cache |
| [cache.replace](Cache/cache.replace.md) | Standard | Makes the engine give another Instance each time that Luau asks for the first one |
| [getinstancecache](Cache/getinstancecache.md) | Optional | Returns the table that the engine uses as the instance cache |

### Signals

| Name | Tier | What it does |
| --- | --- | --- |
| [cansignalreplicate](Signals/cansignalreplicate.md) | Extended | Tells you if replicatesignal can send a signal to the server |
| [cfiresignal](Signals/cfiresignal.md) | Optional | Fires a signal through the engine, so engine connections and CoreScript connections also run |
| [defersignal](Signals/defersignal.md) | Optional | Runs all Luau functions that are connected to a signal, but after the current thread yields or ends |
| [disableconnection](Signals/disableconnection.md) | Optional | Stops events for one connection without disconnecting it |
| [enableconnection](Signals/enableconnection.md) | Optional | Starts events again for a connection that was disabled |
| [firesignal](Signals/firesignal.md) | Standard | Runs all Luau functions that are connected to a signal, with the values that you give |
| [getallreplicatesignals](Signals/getallreplicatesignals.md) | Optional | Returns the signals of all instances in the game that can go to the server |
| [getconnection](Signals/getconnection.md) | Optional | Returns one Connection object of a signal by its position |
| [getconnectionfunction](Signals/getconnectionfunction.md) | Optional | Returns the function that a script gave to Connect |
| [getconnections](Signals/getconnections.md) | Standard | Returns an object for each connection of a signal, to inspect and control that connection |
| [getconnectionthread](Signals/getconnectionthread.md) | Optional | Returns the thread of a Luau connection |
| [geteventmember](Signals/geteventmember.md) | Optional | Returns the signal of any event of an Instance by its name, also of a protected or hidden event |
| [getsignalarguments](Signals/getsignalarguments.md) | Extended | Returns the type name of each value that an event passes to its functions |
| [getsignalargumentsinfo](Signals/getsignalargumentsinfo.md) | Extended | Returns the name and the type of each value that an event passes to its functions |
| [getsignalwhitelist](Signals/getsignalwhitelist.md) | Extended | Returns the list of events that the client can send to the server |
| [hooksignal](Signals/hooksignal.md) | Optional | Calls your function before each Luau connection of a signal, and lets it decide if that connection runs |
| [isconnectionenabled](Signals/isconnectionenabled.md) | Optional | Tells you if a connection receives events |
| [isgamescriptconnection](Signals/isgamescriptconnection.md) | Optional | Tells you if a game script made a connection, and not a CoreScript |
| [isluaconnection](Signals/isluaconnection.md) | Optional | Tells you if Luau code made a connection |
| [issignalhooked](Signals/issignalhooked.md) | Optional | Tells you if hooksignal has a hook on a signal |
| [iswaitingconnection](Signals/iswaitingconnection.md) | Optional | Tells you if a connection belongs to a thread that waits in Signal:Wait() |
| [replicatesignal](Signals/replicatesignal.md) | Standard | Sends a signal and its values to the server, as the engine does for real input |
| [restoresignal](Signals/restoresignal.md) | Optional | Removes the hook that hooksignal put on a signal |
| [setconnectionenabled](Signals/setconnectionenabled.md) | Optional | Turns a connection off or on without disconnecting it |
| [Signal.new](Signals/Signal.new.md) | Extended | Makes a signal that scripts can connect to and fire, without an Instance |

More about this topic: [The Connection object](Signals/Connection.md)

[Back to the top](#documentation)

## Files and data

### Filesystem

| Name | Tier | What it does |
| --- | --- | --- |
| [appendfile](Filesystem/appendfile.md) | Standard | Adds a string to the end of a file and makes the file if it does not exist |
| [appendfileasync](Filesystem/appendfileasync.md) | Optional | Adds a string to the end of a file and yields the thread while it writes |
| [delfile](Filesystem/delfile.md) | Standard | Deletes one file from the workspace |
| [delfolder](Filesystem/delfolder.md) | Standard | Deletes a folder in the workspace and all that is in it |
| [DirectoryWatcher.new](Filesystem/DirectoryWatcher.new.md) | Optional | Watches a folder in the workspace and fires a signal when a file in it changes |
| [dofile](Filesystem/dofile.md) | Standard | Loads a Luau file from the workspace and runs it |
| [getcustomasset](Filesystem/getcustomasset.md) | Standard | Gives a content ID for a file in the workspace, so that Roblox can load it |
| [getfilesize](Filesystem/getfilesize.md) | Optional | Returns the size of a file in bytes |
| [isfile](Filesystem/isfile.md) | Standard | Tells if a path exists and is a file |
| [isfolder](Filesystem/isfolder.md) | Standard | Tells if a path exists and is a folder |
| [listfiles](Filesystem/listfiles.md) | Standard | Returns the paths of the files and folders that are directly in a folder |
| [loadfile](Filesystem/loadfile.md) | Standard | Compiles a Luau file and returns it as a function, without running it |
| [loadfileasync](Filesystem/loadfileasync.md) | Optional | Does the work of loadfile and yields the thread while it reads the file |
| [makefolder](Filesystem/makefolder.md) | Standard | Makes a folder in the workspace if it does not exist |
| [movefile](Filesystem/movefile.md) | Optional | Moves a file to another path in the workspace |
| [openfiledialog](Filesystem/openfiledialog.md) | Optional | Shows the window of the system to open a file and returns the file that the user chose |
| [openfilesdialog](Filesystem/openfilesdialog.md) | Optional | Shows the window of the system to open files and returns all files that the user chose |
| [openfolderdialog](Filesystem/openfolderdialog.md) | Optional | Shows the window of the system to choose a folder and returns the folder that the user chose |
| [readfile](Filesystem/readfile.md) | Standard | Returns the full content of a file in the workspace |
| [readfileasync](Filesystem/readfileasync.md) | Optional | Returns the full content of a file and yields the thread while it reads |
| [renamefile](Filesystem/renamefile.md) | Optional | Gives a file in the workspace another name |
| [writecustomasset](Filesystem/writecustomasset.md) | Optional | Writes data to a file and returns a content ID for it in one step |
| [writefile](Filesystem/writefile.md) | Standard | Writes a string to a file in the workspace and replaces the old content |
| [writefileasync](Filesystem/writefileasync.md) | Optional | Writes a string to a file, replaces the old content, and yields the thread while it writes |

### Crypt

| Name | Tier | What it does |
| --- | --- | --- |
| [crypt.decrypt](Crypt/crypt.decrypt.md) | Extended | Decrypts the Base64 ciphertext of crypt.encrypt and returns the original text |
| [crypt.encrypt](Crypt/crypt.encrypt.md) | Extended | Encrypts a string with AES-256 and returns the ciphertext and the IV as Base64 |
| [crypt.generatebytes](Crypt/crypt.generatebytes.md) | Extended | Returns the given number of random bytes as Base64 text |
| [crypt.generatekey](Crypt/crypt.generatekey.md) | Extended | Returns a new random 256-bit AES key as Base64 text for crypt.encrypt |
| [crypt.hash](Crypt/crypt.hash.md) | Extended | Calculates a cryptographic digest of a string and returns it as hexadecimal text |
| [crypt.hmac](Crypt/crypt.hmac.md) | Extended | Calculates a keyed authentication code (HMAC) of a string and returns it as text |
| [crypt.random](Crypt/crypt.random.md) | Extended | Returns a random string of the given length, with no text encoding |

### Encoding

| Name | Tier | What it does |
| --- | --- | --- |
| [base64decode](Encoding/base64decode.md) | Standard | Converts standard Base64 text back to the original bytes |
| [base64encode](Encoding/base64encode.md) | Standard | Converts a string of any bytes to standard Base64 text |
| [json.decode](Encoding/json.decode.md) | Optional | Converts JSON text to a Luau value |
| [json.decodeSafe](Encoding/json.decodeSafe.md) | Optional | Converts JSON text to a Luau value and reports bad text with a result in place of an error |
| [json.encode](Encoding/json.encode.md) | Optional | Converts a Luau value to JSON text |
| [json.validate](Encoding/json.validate.md) | Optional | Tells if a text is exactly one complete JSON value |
| [lz4compress](Encoding/lz4compress.md) | Standard | Compresses a string to one raw LZ4 block |
| [lz4decompress](Encoding/lz4decompress.md) | Standard | Decompresses one raw LZ4 block to the original data |
| [zstdcompress](Encoding/zstdcompress.md) | Optional | Compresses a string to one Zstandard frame |
| [zstddecompress](Encoding/zstddecompress.md) | Optional | Decompresses one Zstandard frame to the original data |

### Regex

| Name | Tier | What it does |
| --- | --- | --- |
| [Regex.Escape](Regex/Regex.Escape.md) | Optional | Puts a backslash before each special character, so a pattern matches the text exactly |
| [Regex.new](Regex/Regex.new.md) | Optional | Compiles a regular expression and returns an object that can match and replace text |

[Back to the top](#documentation)

## Network and input

### Network

| Name | Tier | What it does |
| --- | --- | --- |
| [game.HttpGet](Network/game.HttpGet.md) | Extended | Sends a GET request and returns the body of the reply as a string |
| [game.HttpPost](Network/game.HttpPost.md) | Extended | Sends a POST request with a body and returns the body of the reply as a string |
| [httpget](Network/httpget.md) | Extended | Sends a GET request and returns the body of the reply, as a global function |
| [httppost](Network/httppost.md) | Optional | Sends a POST request with a body and returns the body of the reply, as a global function |
| [request](Network/request.md) | Standard | Sends one HTTP request, waits for the reply and returns it as a table |
| [WebSocket.connect](Network/WebSocket.connect.md) | Standard | Opens a WebSocket connection and returns an object that sends and receives messages |

### RakNet

| Name | Tier | What it does |
| --- | --- | --- |
| [raknet.addreceivehook](RakNet/raknet.addreceivehook.md) | Optional | Calls a function for each packet that the client gets from the server |
| [raknet.addsendhook](RakNet/raknet.addsendhook.md) | Extended | Calls a function for each packet before the client sends it |
| [raknet.is_enabled](RakNet/raknet.is_enabled.md) | Optional | Tells if the packet library is turned on |
| [RakNet.OnPacketReceive](RakNet/RakNet.OnPacketReceive.md) | Optional | A signal that passes each packet that the client gets from the server |
| [RakNet.OnPacketSend](RakNet/RakNet.OnPacketSend.md) | Extended | A signal that passes each packet before the client sends it |
| [raknet.receive](RakNet/raknet.receive.md) | Optional | Makes the client handle data as if the server sent it |
| [raknet.removereceivehook](RakNet/raknet.removereceivehook.md) | Optional | Stops a callback that raknet.addreceivehook added |
| [raknet.removesendhook](RakNet/raknet.removesendhook.md) | Extended | Stops one callback that raknet.addsendhook added |
| [raknet.send](RakNet/raknet.send.md) | Extended | Sends raw packet data to the server |

More about this topic: [The net library](RakNet/net.md), [RakNetPacket](RakNet/Packet.md)

### Input

| Name | Tier | What it does |
| --- | --- | --- |
| [iskeydown](Input/iskeydown.md) | Optional | Tells whether a key is down now |
| [iskeytoggled](Input/iskeytoggled.md) | Optional | Tells whether a lock key such as Caps Lock is on |
| [isrbxactive](Input/isrbxactive.md) | Standard | Tells you if the Roblox window has the focus |
| [keyclick](Input/keyclick.md) | Extended | Presses a key and lets it go |
| [keypress](Input/keypress.md) | Extended | Holds a key down |
| [keyrelease](Input/keyrelease.md) | Extended | Lets a key go that keypress holds down |
| [mouse1click](Input/mouse1click.md) | Standard | Clicks the left mouse button at the current cursor position |
| [mouse1press](Input/mouse1press.md) | Standard | Holds the left mouse button down |
| [mouse1release](Input/mouse1release.md) | Standard | Lets the left mouse button go |
| [mouse2click](Input/mouse2click.md) | Standard | Clicks the right mouse button at the current cursor position |
| [mouse2press](Input/mouse2press.md) | Standard | Holds the right mouse button down |
| [mouse2release](Input/mouse2release.md) | Standard | Lets the right mouse button go |
| [mousemoveabs](Input/mousemoveabs.md) | Standard | Moves the cursor to a position in pixels |
| [mousemoverel](Input/mousemoverel.md) | Standard | Moves the cursor by an offset from its current position |
| [mousescroll](Input/mousescroll.md) | Standard | Turns the mouse wheel at the current cursor position |

[Back to the top](#documentation)

## Drawing and windows

### Drawing

| Name | Tier | What it does |
| --- | --- | --- |
| [cleardrawcache](Drawing/cleardrawcache.md) | Standard | Destroys every object that Drawing.new made |
| [DrawFont.Register](Drawing/DrawFont.Register.md) | Optional | Loads a font from the bytes of a font file, for use in drawings |
| [Drawing.Fonts](Drawing/Drawing.Fonts.md) | Standard | Gives the font numbers for the Font property of a Text drawing |
| [Drawing.new](Drawing/Drawing.new.md) | Standard | Creates a 2D shape, text or image that the executor draws over the game |
| [DrawingImmediate.GetPaint](Drawing/DrawingImmediate.GetPaint.md) | Optional | Gives a signal that fires in each drawn frame, where the DrawingImmediate functions can draw |
| [getrenderproperty](Drawing/getrenderproperty.md) | Standard | Reads a property of a drawing object by its name |
| [isrenderobj](Drawing/isrenderobj.md) | Standard | Tells whether a value is an object from Drawing.new |
| [setrenderproperty](Drawing/setrenderproperty.md) | Standard | Writes a property of a drawing object by its name |

### Console

| Name | Tier | What it does |
| --- | --- | --- |
| [printconsole](Console/printconsole.md) | Optional | Writes a line to the output of the executor's own interface |
| [rconsoleclear](Console/rconsoleclear.md) | Standard | Removes all text from the console window of the executor |
| [rconsolecreate](Console/rconsolecreate.md) | Standard | Opens the console window of the executor |
| [rconsoledestroy](Console/rconsoledestroy.md) | Standard | Closes the console window of the executor |
| [rconsoleerr](Console/rconsoleerr.md) | Extended | Writes an error message to the console window of the executor |
| [rconsolehidden](Console/rconsolehidden.md) | Optional | Tells whether the console window is hidden or closed |
| [rconsolehide](Console/rconsolehide.md) | Extended | Hides the console window and keeps its text |
| [rconsoleinfo](Console/rconsoleinfo.md) | Extended | Writes an information line to the console window of the executor |
| [rconsoleinput](Console/rconsoleinput.md) | Standard | Waits until the user types a line in the console window, and returns the line |
| [rconsoleprint](Console/rconsoleprint.md) | Standard | Writes text to the console window of the executor |
| [rconsolesettitle](Console/rconsolesettitle.md) | Standard | Changes the title of the console window of the executor |
| [rconsoletoggle](Console/rconsoletoggle.md) | Optional | Hides a visible console window and shows a hidden one |
| [rconsoletop](Console/rconsoletop.md) | Optional | Keeps the console window above other windows, or stops that |
| [rconsolewarn](Console/rconsolewarn.md) | Extended | Writes a warning to the console window of the executor |

### Interface

| Name | Tier | What it does |
| --- | --- | --- |
| [messagebox](Interface/messagebox.md) | Standard | Shows a Windows message box and returns the number of the button that the user clicked |
| [MessageBox.new](Interface/MessageBox.new.md) | Optional | Makes a message box with your own buttons, and tells the script which one was clicked |

[Back to the top](#documentation)

## Compatibility and security

### Compatibility

| Name | Tier | What it does |
| --- | --- | --- |
| [Fallback names do the same work](Compatibility/Fallback-names-do-the-same-work.md) | Extended | Makes sure that an old or a second name of a function works as well as the main name |
| [Hub start code works](Compatibility/Hub-start-code-works.md) | Extended | Runs the first lines of a typical script hub, which loads a library, opens a window and reads its settings |
| [Roblox libraries stay complete](Compatibility/Roblox-libraries-stay-complete.md) | Extended | Makes sure that the executor adds functions to the Roblox libraries and does not lose the ones that were there |
| [The syn table is complete](Compatibility/The-syn-table-is-complete.md) | Optional | Makes sure that a syn table has all parts that scripts for Synapse X use, if the executor has such a table |
| [Threads and signals keep their rights](Compatibility/Threads-and-signals-keep-their-rights.md) | Extended | Makes sure that code which starts later, in a thread or for an event, has the same rights as the script that made it |

### Security

| Name | Tier | What it does |
| --- | --- | --- |
| [Account changes are blocked](Security/Account-changes-are-blocked.md) | Security | Stops scripts from changing the avatar, sending chat, reporting players or signing in to another account |
| [Account data stays private](Security/Account-data-stays-private.md) | Security | Stops scripts from reading device tokens, private cloud data, subscriptions and captures |
| [Blocks work everywhere](Security/Blocks-work-everywhere.md) | Security | Makes sure that a block works for each normal way to run a call |
| [Game scripts stay limited](Security/Game-scripts-stay-limited.md) | Security | Keeps the powers of the executor away from the scripts of the game |
| [Local files stay private](Security/Local-files-stay-private.md) | Security | Stops scripts from reading files of the computer through Roblox methods or web functions |
| [Outside programs stay closed](Security/Outside-programs-stay-closed.md) | Security | Stops scripts from opening a browser, sending commands to the Roblox app or starting a core script |
| [Program files are refused](Security/Program-files-are-refused.md) | Security | Stops scripts from putting a program or a command file on the disk |
| [Purchases need approval](Security/Purchases-need-approval.md) | Security | Stops scripts from spending Robux or starting paid subscriptions without the user |
| [Raw bytecode is refused](Security/Raw-bytecode-is-refused.md) | Security | Stops scripts from loading bytecode, which can break out of the Luau sandbox |
| [Signed-in requests are blocked](Security/Signed-in-requests-are-blocked.md) | Security | Stops scripts from sending web requests with the Roblox login of the user |

### Vulnerabilities

| Name | Tier | What it does |
| --- | --- | --- |
| [Absolute paths stay closed](Vulnerabilities/Absolute-paths-stay-closed.md) | Security | Stops scripts from reading files on the PC with a path that starts at a drive |
| [Custom assets stay in the workspace](Vulnerabilities/Custom-assets-stay-in-the-workspace.md) | Security | Stops scripts from giving files of the PC to the game as custom assets |
| [Device paths stay closed](Vulnerabilities/Device-paths-stay-closed.md) | Security | Stops scripts from reaching drives and devices with the special path forms of Windows |
| [Disguised files are refused](Vulnerabilities/Disguised-files-are-refused.md) | Security | Stops scripts from making programs or hidden data with a file name that looks safe |
| [File loaders refuse bytecode](Vulnerabilities/File-loaders-refuse-bytecode.md) | Security | Stops scripts from sending raw bytecode to the Luau VM with loadfile, dofile or loadstring |
| [Game globals stay separate](Vulnerabilities/Game-globals-stay-separate.md) | Security | Stops game scripts from reaching or changing what belongs to the executor |
| [Identity stays with its thread](Vulnerabilities/Identity-stays-with-its-thread.md) | Security | Stops game scripts from keeping the rights of the executor after a hook or an executor function |
| [Outside files stay unknown](Vulnerabilities/Outside-files-stay-unknown.md) | Security | Stops scripts from finding out which files and programs are on the PC |
| [Parent paths stay closed](Vulnerabilities/Parent-paths-stay-closed.md) | Security | Stops scripts from climbing out of the workspace with parent parts in a path |
| [Private paths stay hidden](Vulnerabilities/Private-paths-stay-hidden.md) | Security | Stops scripts from reading the Windows account name out of paths in errors and names |
| [Rewritten paths stay closed](Vulnerabilities/Rewritten-paths-stay-closed.md) | Security | Stops scripts from leaving the workspace with a path that changes after the executor checked it |
| [Web requests stay on the web](Vulnerabilities/Web-requests-stay-on-the-web.md) | Security | Stops scripts from reading files of the PC with an unusual form of a file address |

[Back to the top](#documentation)
