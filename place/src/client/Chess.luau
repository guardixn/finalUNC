--!strict
local CollectionService: CollectionService = game:GetService("CollectionService")
local Players: Players = game:GetService("Players")
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService: TweenService = game:GetService("TweenService")
local UserInputService: UserInputService = game:GetService("UserInputService")

local Hint = require(script.Parent.Core.Hint)
local Panel = require(script:WaitForChild("Panel"))
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Chess"))
local Set = require(script:WaitForChild("Set"))
local Types = require(script.Parent.Core.Types)
local View = require(script.Parent.Core.View)

type Table = {
    Model: Instance,
    Set: Set.Set,
    Panel: Panel.Panel,
    Position: Rules.Position?,
    Side: boolean?,
    Chosen: number?,
    Free: boolean
}

local Rate: number = 4
local NearDistance: number = 60
local EyeHeight: number, EyeBack: number = 4.5, 2.7
local Glide: TweenInfo = TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

local Tables: {Table} = {}

local function GetSeat(): BasePart?
    local Character: Model? = Players.LocalPlayer.Character
    local Humanoid: Humanoid? = Character and Character:FindFirstChildOfClass("Humanoid")

    return Humanoid and Humanoid.SeatPart
end

local function IsMyTurn(Self: Table): boolean
    return Self.Side ~= nil
        and Self.Position ~= nil
        and Self.Position.White == Self.Side
        and Self.Model:GetAttribute("Live") == true
end

local function Draw(Self: Table): ()
    local Position: Rules.Position?, Last: unknown = Self.Position, Self.Model:GetAttribute("Last")
    Set.Clear(Self.Set)
    if not Position then
        return
    end

    for Square: string in string.gmatch(type(Last) == "string" and Last or "", "%d+") do
        Set.Mark(Self.Set, tonumber(Square) :: number, "Last")
    end

    if Rules.IsCheck(Position, Position.White) then
        Set.Mark(Self.Set, table.find(Position.Board, Position.White and "K" or "k") :: number, "Check")
    end

    if not Self.Chosen then
        return
    end

    Set.Mark(Self.Set, Self.Chosen, "Chosen")
    for _, v: Rules.Move in Rules.GetMoves(Position, Self.Chosen) do
        if not v.Promote or v.Promote == "Q" then
            Set.Mark(Self.Set, v.To, "Target")
        end
    end
end

local function Refresh(Self: Table): ()
    local Position: Rules.Position? = Set.Read(Self.Model:GetAttribute("State"))
    if not Position then
        return
    end

    Self.Position, Self.Chosen = Position, nil
    Panel.Ask(Self.Panel, nil)
    Set.Show(Self.Set, Position.Board, View.Distance(Self.Set.Field.Position) < NearDistance)
    Draw(Self)
end

local function Send(Self: Table, From: number, To: number, Promote: string?): ()
    local Remote: RemoteEvent = ReplicatedStorage:WaitForChild("Lobby"):WaitForChild("Chess") :: RemoteEvent
    Self.Chosen = nil
    Draw(Self)
    Remote:FireServer(From, To, Promote)
end

local function Press(Self: Table, Square: number): ()
    local Position: Rules.Position? = Self.Position
    if not Position or not IsMyTurn(Self) then
        return
    end

    Panel.Ask(Self.Panel, nil)

    local From: number? = Self.Chosen
    for _, v: Rules.Move in From and Rules.GetMoves(Position, From) or {} do
        if v.To ~= Square then
            continue
        end

        if v.Promote then
            Panel.Ask(Self.Panel, function(Letter: string)
                Send(Self, v.From, v.To, Letter)
            end)
        else
            Send(Self, v.From, v.To)
        end

        return
    end

    local Piece: string = Position.Board[Square]
    local IsMine: boolean = Piece ~= "" and (Piece == string.upper(Piece)) == Self.Side
    Self.Chosen = IsMine and Square ~= From and Square or nil
    Draw(Self)
end

local function SetCamera(Self: Table): ()
    local Camera: Camera = workspace.CurrentCamera
    if Self.Side == nil or Self.Free then
        Camera.CameraType = Enum.CameraType.Custom
        return
    end

    local Way: number, Field: CFrame = Self.Side and 1 or -1, Self.Set.Field.CFrame
    local Eye: Vector3 = (Field * CFrame.new(0, EyeHeight, Way * EyeBack)).Position
    Camera.CameraType = Enum.CameraType.Scriptable
    TweenService:Create(Camera, Glide, {CFrame = CFrame.lookAt(Eye, Field.Position)}):Play()
end

local function CheckSeat(Self: Table): ()
    local Seat: BasePart?, Side: boolean? = GetSeat(), nil
    if Seat and Seat.Parent == Self.Model then
        Side = Seat.Name == "White"
    end

    if Self.Side ~= Side then
        Self.Side, Self.Chosen, Self.Free = Side, nil, false
        Panel.Ask(Self.Panel, nil)
        SetCamera(Self)
        Draw(Self)
    end
end

local function GetWords(Self: Table): string
    local Note: string, End: unknown = (Self.Model:GetAttribute("Note") :: string?) or "", Self.Model:GetAttribute("MoveEnd")
    if type(End) ~= "number" then
        return Note
    end

    local Left: number = math.max(math.ceil(End - workspace:GetServerTimeNow()), 0)

    return `{Note}  {Left // 60}:{string.format("%02d", Left % 60)}`
end

local function Write(Self: Table): ()
    CheckSeat(Self)

    local Words: string, Seated: boolean = GetWords(Self), Self.Side ~= nil
    Hint.Show(Self.Panel.Hint, Seated and (IsMyTurn(Self) and `Your turn. {Words}` or Words) or nil)
    local Text: string = Seated and "" or Words
    if Self.Panel.Sign.Text ~= Text then
        Self.Panel.Sign.Text = Text
    end
end

local function Tap(Position: Vector2, IsUsed: boolean): ()
    if IsUsed then
        return
    end

    for _, v: Table in Tables do
        if v.Side ~= nil then
            local Square: number? = Set.GetSquare(v.Set, workspace.CurrentCamera:ScreenPointToRay(Position.X, Position.Y))
            if Square then
                Press(v, Square)
            end
        end
    end
end

local function AddTable(Model: Instance): ()
    local Board: Set.Set, Self: Table = Set.New(Model), {} :: any
    Self.Model, Self.Set, Self.Free = Model, Board, false
    Self.Panel = Panel.New(Board.Field, function()
        Self.Free = not Self.Free
        SetCamera(Self)
    end)
    table.insert(Tables, Self)
    Model:GetAttributeChangedSignal("State"):Connect(function()
        Refresh(Self)
    end)
    Model:GetAttributeChangedSignal("Last"):Connect(function()
        Draw(Self)
    end)
    Refresh(Self)
end

local function Start(Context: Types.Context): ()
    for _, v: Instance in CollectionService:GetTagged("ChessTable") do
        AddTable(v)
    end

    UserInputService.InputBegan:Connect(function(Input: InputObject, IsUsed: boolean)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 then
            Tap(Vector2.new(Input.Position.X, Input.Position.Y), IsUsed)
        end
    end)
    UserInputService.TouchTapInWorld:Connect(function(Position: Vector2, IsUsed: boolean)
        Tap(Position, IsUsed)
    end)
    Context.Every("Chess", Rate, function()
        for _, v: Table in Tables do
            if v.Side ~= nil or GetSeat() ~= nil or View.Distance(v.Set.Field.Position) < NearDistance then
                Write(v)
            end
        end
    end)
end

return {Start = Start}
