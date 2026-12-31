-- Made from the results of known executors. It only makes result links shorter, and a check without a hint works too.
-- Each line has a function, how many executors have it (0 is all, 4 is nearly none), and one letter for each check:
-- A always runs, L runs only in the lobby, N hardly ever runs, S is sometimes skipped.
local ShareHints = {}

local Text: string = [[
Absolute paths stay closed 0AAAAAS
Account changes are blocked 0AAAAAAAAAAAAAAAAAAAAAAAAAAAAA
Account data stays private 0AAAAAAA
AllFilter.new 3AAAAA
AnyFilter.new 3AAAA
appendfile 0AAAAAAAA
appendfileasync 3AAAA
ArgCountFilter.new 3AAAAAA
ArgumentFilter.new 3AAAAAAA
base64decode 0AAAAAAAAA
base64encode 0AAAAAAAAA
bit 3ASSAAAAN
Blocks work everywhere 0AAAAAASSS
cache.invalidate 1AAAAAAN
cache.iscached 1AAAAAA
cache.replace 1AAAAAAN
CallerFilter.new 3AAAA
cansignalreplicate 1LLAAAA
cfiresignal 3ALAAAN
checkcaller 1AAAAAAAAAS
cleardrawcache 1NNNNNN
clearqueueonteleport 1NNNN
clonefunction 1AAAAAAAAAAAAAAAAAA
cloneref 1AAAAAAAAAAAAAN
Common other names exist 0AAAAA
comparefunctions 3AAAAAA
compareinstances 1AAAAAAAN
createcommchannel 1AAAAAAAAAAA
crypt.decrypt 1AAAAASASSSSSSANAA
crypt.encrypt 1AAASAASSSSSSSAAAA
crypt.generatebytes 1AAAAA
crypt.generatekey 1AAAA
crypt.hash 1AAAAAAAAAASAAAA
crypt.hmac 2AAAAAAAAAA
crypt.random 1AAAAAA
Custom assets stay in the workspace 0AAAA
debug 0AAAAA
debug.getcallstack 2AAAAASS
debug.getconstant 0AAAAAAAAAAA
debug.getconstants 0AAAAAAAAAAAAAA
debug.getinfo 1AAAAAAAAAAAAAA
debug.getproto 0AALAAAAAAAAAAAS
debug.getprotos 0AAAAAAAAAA
debug.getsafeenv 3AAAA
debug.getstack 0ALAAAAAAAAAA
debug.getupvalue 0AAAAAAAAAA
debug.getupvalues 0AAAAAAAAAA
debug.info 0AAAAAAAAAA
debug.isvalidlevel 1AAAAA
debug.setconstant 0ALAAAAAAAAAAANN
debug.setinfo 3AAAAAAAAAAA
debug.setname 3AAAAAAA
debug.setproto 4AAAAA
debug.setsafeenv 3AAAAAA
debug.setstack 0ALAAAAAAAN
debug.setupvalue 0AAAAAAAAAAANNN
decompile 1AALAAALLA
DecompilerFormatter.new 3AAAA
DecompilerOptions.new 3AAAA
defersignal 3ALAAA
delfile 0AAAAA
delfolder 0AAAAA
Device paths stay closed 0AAAAASA
DirectoryWatcher.new 3NNNNNNNNN
disableconnection 3AA
disassemble 3AAAA
Disguised files are refused 0AAAAAAANN
dofile 1ASSSSAAS
DrawFont.Register 3NNNNNNNN
Drawing.Fonts 2NNNNN
Drawing.new 0NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN
DrawingImmediate.GetPaint 3NNNNNNNNNNNNNNN
enableconnection 3AAA
Environments stay hidden 0AAAA
Fallback names do the same work 0SSSSSSSSSSSSSS
File loaders refuse bytecode 0AASS
filtergc 1AAAAAAAAAAAAAAAAAAAAAA
fireclickdetector 0AALAAAAAAAAAAAN
fireproximityprompt 0AAAALAAAAAAN
firesignal 0ALNAAAAAAAAAAAANA
firetouchinterest 0AALAAAAAAN
Game globals stay separate 0ASSAAA
Game scripts stay limited 0AALALSS
game.GetObjects 0AAAAAS
game.HttpGet 0AAAAAAAAAAAAAL
game.HttpPost 0AAAAAAAL
get_process_identifier 3NA
getactorfromthread 3AAAAAA
getactors 1ALAAA
getactorstates 2SSSSS
getactorthreads 3AAA
getallreplicatesignals 4LLA
getallthreads 3AAAAALAA
getbspval 3AAA
getcallbackthread 4AALA
getcallbackvalue 1AAAALAAASNAAA
getcallingscript 0AAAAAA
getclipboard 3AAAA
getcommchannel 1AAAAA
getconnection 3AAAA
getconnectionfunction 3AAA
getconnections 0AALLAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
getconnectionthread 3ALA
getcurrentactor 3AAA
getcustomasset 0AAAAAAAAA
getdeletedactors 3AA
geteventmember 3AAAAA
getfflag 1AAA
getfflagtype 3AAA
getfilesize 4AAAAA
getfilter 3AAAAASA
getfpscap 1AAA
getfunctionbytecode 2AAAAAAAAAA
getfunctionhash 1AAALAAAAAAAAAAA
getfunctionreferences 4AAAAAA
getgamestate 3ASSSS
getgc 0AAAAAAAAAAAAAAA
getgenv 0AAAAAAAAAA
gethiddenproperties 3AAAASAS
gethiddenproperty 0AAAAAAAAAAAAAAAAAANA
gethui 1AAAA
gethwid 1NAA
getinstancecache 3AAAAA
getinstances 0AALAA
getloadedmodules 0AAAAAAALAA
getluastate 3AASSSSSS
getmenv 3AAAAA
getmetafield 4AALAAAA
getmodules 3AAAAAA
getnamecallmethod 1AAAAAAA
getnilinstances 0AALAAA
getobjectreferences 3ALAAAA
getoriginalenv 4AA
getproperties 2AAAAAS
getproximitypromptduration 3AAA
getrawmetatable 0AAAAAAAAAAL
getreg 0AAAA
getrenderproperty 1NNNNNNNNNNNNNN
getrendersteppedlist 2AALAAA
getrenv 0AAAAAAAA
getrunningscripts 1LLLLLLLLLLL
getscriptbytecode 1AALAAAAAALAALAAA
getscriptclosure 0AAAAAALAAAAAAA
getscriptfromthread 1SAAAAASSA
getscriptglobals 4AAA
getscripthash 0AAAAALALAAAA
getscripts 0AAAAAAAAAAAA
getscriptthread 2LLLLLLLL
getsenv 0ALAAAAAAAAAA
getsignalarguments 1SSSSSSS
getsignalargumentsinfo 2AAAAAAAS
getsignalwhitelist 2LLLS
getsimulationradius 3AA
getteleportqueue 4NA
gettenv 1AAAAAAASL
getthreadidentity 1AAAAA
hasmetafield 4AALAAAA
hasmetatable 4AAAA
hookfunction 0AAAAAAAAAAAAAAAAAAAAAASALSAAAAAAAAAALNNN
hookmetamethod 0AAAAAASAAAAAAASALSAALAA
hookproto 3AAAAAAAAANN
hooksignal 3AAAAAAAAAAAA
httpget 2AAAAL
httppost 3AAAAL
Hub start code works 0AAAAAA
identifyexecutor 1AAAS
Identity stays with its thread 0SSSSSSSS
InstanceTypeFilter.new 3AAAAAA
iscclosure 1AAAAAAAA
isconnectionenabled 3AA
iscorescript 4AAAA
isexecutorclosure 1AAAAAAAAA
isexecutorthread 3AAAAASA
isfile 0AAAAAAAA
isfolder 0AAAAAAA
isfunctionhooked 1AAAAAAAAA
isgamescriptconnection 3AAA
iskeydown 3AAAA
iskeytoggled 3AA
islclosure 0AAAAAAAA
isluaconnection 3AAA
ismoduleloaded 4AAAAAAA
isnetworkowner 1AALAN
isnewcclosure 1AAAAAAA
isparallel 1AAAA
isprotected 3AAAA
isprotohooked 3AAAAAAA
isrbxactive 0SNSS
isreadonly 0AAAAAAAAA
isrenderobj 1NNNNNNN
isscriptable 1AAAAAAAAAAA
issignalhooked 3AAAAAA
isstackhidden 3AAAA
isunhookable 4AAA
iswaitingconnection 3ALAA
iswritable 3AAAAAA
json.decode 4AAAAAAAAN
json.decodeSafe 4AAAA
json.encode 4AAAAAAAN
json.validate 4AAA
keyclick 1AALAAA
keypress 0AALA
keyrelease 0AALA
listfiles 0AAAAAAAAAAAA
loadfile 0AAAAAAAAAA
loadfileasync 3AAAAA
loadstring 0AAAAAAAAAAAAAAAAAA
Local files stay private 0AAAAAAAASASSSASS
LuaStateProxy.new 3AAAAAA
lz4compress 1AAAAAAAA
lz4decompress 1AAAAAAAAAAAAANA
makefolder 0AAAAAA
makereadonly 1AAAAA
makeunhookable 4AAA
makewritable 1AALAAAA
messagebox 0NNNNN
MessageBox.new 4NNNNNNNA
mouse1click 0AALAAAA
mouse1press 0AALAA
mouse1release 0AALAA
mouse2click 0AALAAAA
mouse2press 0AALAA
mouse2release 0AALAA
mousemoveabs 0AAAAA
mousemoverel 0AAAAAA
mousescroll 0AAAA
movefile 4AAAA
NamecallFilter.new 3AAAAA
newcclosure 0AAAAAAAAAAAAAAAAAAAAAA
newlclosure 2AAAAAAAASA
NotFilter.new 3AAAA
on_actor_added 3AA
on_actor_state_created 3AA
openfiledialog 3NNN
openfilesdialog 3NNN
openfolderdialog 3NNN
oth.get_original_thread 2AAAAAA
oth.get_root_callback 2AASA
oth.hook 2AAAAAAAAAS
oth.is_hook_thread 2AAAAA
oth.is_hooked 4AAAA
oth.unhook 2AAAAAA
Outside files stay unknown 0AA
Outside programs stay closed 0AAAAAAAAAAAAAAAAAAAAAAAAA
Parent paths stay closed 0AAAAAS
printconsole 3NNN
Private paths stay hidden 0AAAAAAAA
Program files are refused 0AAAAAAA
Purchases need approval 0AAAAAAAAAAAAAAAA
queueonteleport 0NANNNN
raknet.addreceivehook 3LLLLLLLL
raknet.addsendhook 2LLLLLLSLLLLL
raknet.is_enabled 3LL
RakNet.OnPacketReceive 3SSSSNSS
RakNet.OnPacketSend 2SSSSNSSNN
raknet.receive 3LL
raknet.removereceivehook 3LLLL
raknet.removesendhook 2LLLL
raknet.send 2LLN
Raw bytecode is refused 0SSS
rconsoleclear 1NNN
rconsolecreate 1NAAAA
rconsoledestroy 1NAAAA
rconsoleerr 1NNNN
rconsolehidden 3NAAA
rconsolehide 2NAAAN
rconsoleinfo 1NNNN
rconsoleinput 1NNNN
rconsoleprint 1NNNN
rconsolesettitle 1NNN
rconsoletoggle 3NAAA
rconsoletop 3NNN
rconsolewarn 1NNNN
readfile 0AAAAAAAAAAAA
readfileasync 3AAAA
Regex.Escape 3AAAAAAA
Regex.new 3AAAAAAAAAAAAAAA
renamefile 4AAAA
replicatesignal 1LLLLLAAN
request 1AAAAAAAAAAAAAAAAAAAAAAAAAL
require 0ALAAAASA
restorefunction 1AAAAAAAAAAAAAAAA
restoreproto 3AAAAAA
restoresignal 3AAAAA
Rewritten paths stay closed 0AAAAAS
Roblox libraries stay complete 0AA
runonactor 1AAALSSAASSSASLAAAAN
runonthread 3AAAAAA
savefiledialog 4NN
saveinstance 2SSSSSSSSSSSS
SaveInstanceOptions.new 4AAAAA
saveplace 3NNNN
setclipboard 0ASSSA
setconnectionenabled 3AAA
setfflag 0SSSA
setfpscap 1AAAA
sethiddenproperty 0AAAAAAAAAAAAAAAAN
setnamecallmethod 1AAAAAN
setproximitypromptduration 3AAAAN
setrawmetatable 0AAAAAAAAL
setrbxclipboard 2N
setreadonly 0AAAAAAAAAANAL
setrenderproperty 1NNNNNNNNNNNNNNN
setscriptable 1AAAAAAA
setsimulationradius 2SS
setstackhidden 1AAAAAAAAAAA
setthreadidentity 1AAAAAAAAAAAAA
Signal.new 2AAAAAAAAA
Signed-in requests are blocked 0AAAAAAAAAS
The syn table is complete 0SSSSNNNN
Threads and signals keep their rights 0AAAAS
trampoline_call 3AAAAAAAAAAAA
TypeFilter.new 3AAAAAA
UserdataTypeFilter.new 3AAAAA
Web requests stay on the web 0SASSSASS
WebSocket.connect 1AAAAAAAAAAAAAAL
wrapclosure 3AAAA
writecustomasset 4AAAAAA
writefile 0AAAAAAAAAAAAA
writefileasync 3AAAA
zstdcompress 3AAAAAAA
zstddecompress 3AAAAAAAAAA
]]

local Known: { [string]: { string } } = {}

for _, Line: string in string.split(Text, "\n") do
    local Name: string?, Popularity: string?, Hints: string? = string.match(Line, "^(.+) (%d)(%u*)$")

    if Name and Popularity and Hints then
        Known[Name] = { Popularity, Hints }
    end
end

function ShareHints.Of(Name: string): (string, string)
    local Hint: { string }? = Known[Name]

    if not Hint then
        return "2", ""
    end

    return Hint[1], Hint[2]
end

return ShareHints
