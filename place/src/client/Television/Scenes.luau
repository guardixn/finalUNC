local Kit = require(script.Parent.Kit)
local Puppet = require(script.Parent.Puppet)
local Scenery = require(script.Parent.Scenery)

type Speech = {
    Speaker: string,
    Text: string,
    Progress: number
}

local EyeLevel: {[string]: number} = {Juniper = 1.25, Magnus = 1.5}
local Cameras: {[string]: {Height: number, Side: number, Shift: number, Rise: number, Backdrop: number}} = {
    Wide = {Height = 9.4, Side = 2.4, Shift = 0, Rise = 0.5, Backdrop = 1.2},
    Insert = {Height = 7.1, Side = -1.6, Shift = -3.1, Rise = 0.3, Backdrop = 1.45},
    Medium = {Height = 6.2, Side = 1.2, Shift = 0.3, Rise = 0.3, Backdrop = 1.5},
    Close = {Height = 4.7, Side = -0.8, Shift = -0.2, Rise = 0.2, Backdrop = 1.75}
}
local Spots: {Vector2} = {
    Vector2.new(1226, 342),
    Vector2.new(1172, 196),
    Vector2.new(728, 316),
    Vector2.new(756, 456),
    Vector2.new(726, 186)
}
local Degree: string = utf8.char(176)

local Scenes = {}

local function Place(Scene: Frame, Rect: {number}): ()
    if Scene.Size.X.Offset ~= Rect[3] or Scene.Position.X.Offset ~= Rect[1] then
        Scene.Position = UDim2.fromOffset(Rect[1], Rect[2])
        Scene.Size = UDim2.fromOffset(Rect[3], Rect[4])
    end

    Scene.Rim.Enabled = Rect[3] < Kit.Width
end

local function Fill(Parent: Instance, Layer: number): Frame
    local Scene: Frame = Kit.Make("Frame", Parent, {
        Size = UDim2.fromOffset(Kit.Width, Kit.Height),
        BackgroundColor3 = Kit.Colors.Night,
        ClipsDescendants = true,
        ZIndex = Layer
    })
    Kit.Make("UIStroke", Scene, {Name = "Rim", Color = Kit.Colors.White, Thickness = 8, Enabled = false})

    return Scene
end

local function Backdrop(Parent: Instance, Store: Instance, Seed: number, Close: number): (Frame, (Time: number) -> ())
    local Back: Frame = Kit.Make("Frame", Parent, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(1.2, 1.2),
        BackgroundTransparency = 1,
        ZIndex = 1
    })
    Scenery.Sky(Back, 1)
    local _, World: WorldModel, Camera: Camera =
        Scenery.View(Back, 2, Color3.fromRGB(116, 122, 176), Color3.fromRGB(210, 190, 214), Vector3.new(0.6, -0.5, 0.6))
    Scenery.Village(World, Camera, Store, Seed, Close)

    return Back, Kit.Snowfall(Parent, Kit.Width, Kit.Height, 34, 11, 2)
end

function Scenes.Desk(Parent: Instance, Store: Instance): any
    local Scene: Frame = Fill(Parent, 1)
    local Back: Frame, Snow: (Time: number) -> () = Backdrop(Scene, Store, 21, 0)
    local _, World: WorldModel, Camera: Camera = Scenery.View(
        Scene,
        3,
        Color3.fromRGB(136, 146, 162),
        Color3.fromRGB(226, 214, 200),
        Vector3.new(0.45, -0.55, 0.9)
    )
    Scenery.Studio(World, Store)
    local Anchors: {[string]: any} = {
        Juniper = Puppet.new("Juniper", Store, World),
        Magnus = Puppet.new("Magnus", Store, World)
    }

    return function(
        Shown: boolean,
        Rect: {number},
        Time: number,
        DeltaTime: number,
        Anchor: string,
        Shot: string,
        Push: number,
        Covered: number,
        Speech: Speech?
    )
        Scene.Visible = Shown
        if not Shown then
            return
        end

        Place(Scene, Rect)
        for Name: string, v: any in Anchors do
            v.Model.Parent = Name == Anchor and World or nil
        end

        local View = Cameras[Shot]
        if Back.Size.X.Scale ~= View.Backdrop then
            Back.Size = UDim2.fromScale(View.Backdrop, View.Backdrop)
        end

        Back.Position = UDim2.fromScale(0.5 - View.Shift * 0.02 + Push * 0.006, 0.5)
        Scenery.Aim(
            Camera,
            Vector3.new(View.Shift, EyeLevel[Anchor], 0),
            View.Height * (1 - Push * 0.07),
            View.Side,
            View.Rise,
            Covered
        )
        Snow(Time)

        local Open: number, Round: number = 0, 0
        if Speech and Speech.Speaker == Anchor then
            Open, Round = Puppet.Listen(Speech.Text, Speech.Progress)
        end

        Anchors[Anchor]:Pose(CFrame.new(0, 0, 0), Time, DeltaTime, Open, Round, Shot == "Insert" and 0.24 or 0, 0)
    end
end

function Scenes.Field(Parent: Instance, Store: Instance): any
    local Scene: Frame = Fill(Parent, 1)
    local Back: Frame, FarSnow: (Time: number) -> () = Backdrop(Scene, Store, 77, 4)
    local _, World: WorldModel, Camera: Camera = Scenery.View(
        Scene,
        3,
        Color3.fromRGB(150, 152, 190),
        Color3.fromRGB(255, 214, 180),
        Vector3.new(0.7, -0.5, 0.8)
    )
    local Carl: any = Puppet.new("Carl", Store, World)
    local NearSnow: (Time: number) -> () = Kit.Snowfall(Scene, Kit.Width, Kit.Height, 26, 22, 4)

    return function(
        Shown: boolean,
        Rect: {number},
        Time: number,
        DeltaTime: number,
        Side: number,
        Covered: number,
        Speech: Speech?
    )
        Scene.Visible = Shown
        if not Shown then
            return
        end

        Place(Scene, Rect)
        local ShakeX: number, ShakeY: number = math.noise(Time * 0.8, 3) * 0.16, math.noise(Time * 0.7, 8) * 0.12
        Back.Position = UDim2.fromScale(0.5 - Side * 0.03 - ShakeX * 0.05, 0.5 + ShakeY * 0.05)
        Scenery.Aim(Camera, Vector3.new(Side * 1.7 + ShakeX, 0.55 + ShakeY, 0), 6.4, Side * 0.8, 0.4, Covered)
        FarSnow(Time)
        NearSnow(Time * 1.8 + 40)

        local Open: number, Round: number = 0, 0
        if Speech and Speech.Speaker == "Carl" then
            Open, Round = Puppet.Listen(Speech.Text, Speech.Progress)
        end

        Carl:Pose(CFrame.Angles(0, -0.12, 0), Time, DeltaTime, Open, Round, 0, 0)
    end
end

function Scenes.Picture(Parent: Instance, Store: Instance, Layer: number): any
    local Scene: Frame = Kit.Make("Frame", Parent, {
        BackgroundColor3 = Kit.Colors.White,
        ClipsDescendants = true,
        ZIndex = Layer
    })
    local Shade: UIGradient = Kit.Shade(Scene, Kit.Colors.Blue, Kit.Colors.Navy, 90)
    local Glow: Frame = Kit.Glow(Scene, 0, 0, 430, Kit.Colors.White, 0.5, 1)
    Glow.Position = UDim2.fromScale(0.5, 0.46)
    local Snow: (Time: number) -> () = Kit.Snowfall(Scene, Kit.Width, Kit.Height, 30, 15, 2)
    local _, World: WorldModel, Camera: Camera = Scenery.View(
        Scene,
        3,
        Color3.fromRGB(146, 142, 160),
        Color3.fromRGB(255, 232, 206),
        Vector3.new(0.5, -0.7, 0.7)
    )
    local Base: Part = Scenery.Podium(World, Store, Kit.Colors.White)[1]
    local Border: UIStroke = Kit.Make("UIStroke", Scene, {Color = Kit.Colors.White, Thickness = 8})
    local Props: {[string]: Model} = {}
    local Current: string = ""

    return function(Shown: boolean, Time: number, Name: string, Tint: Color3, Frame: {number}, Covered: number)
        Scene.Visible = Shown
        if not Shown then
            return
        end

        if Current ~= Name then
            if Props[Current] then
                Props[Current].Parent = nil
            end

            Current = Name
            if not Props[Name] then
                Props[Name] = Store:FindFirstChild(Name):Clone()
            end

            Props[Name].Parent = World
            Base.Color = Tint
            Shade.Color = ColorSequence.new(Tint:Lerp(Kit.Colors.White, 0.12), Tint:Lerp(Kit.Colors.Night, 0.68))
        end

        Scene.Position = UDim2.fromOffset(Frame[1], Frame[2])
        Scene.Size = UDim2.fromOffset(Frame[3], Frame[4])
        Border.Enabled = Frame[3] < Kit.Width
        Snow(Time)

        local Tall: number = Props[Name]:GetExtentsSize().Y
        local Bounce: number = math.abs(math.sin(Time * 2.6)) * 0.09
        Props[Name]:PivotTo(
            CFrame.new(0, Tall / 2 - 2.05 + Bounce, 0)
                * CFrame.Angles(0, math.sin(Time * 0.45) * 0.55, math.sin(Time * 2.6) * 0.02)
        )
        Scenery.Aim(
            Camera,
            Vector3.new(0, -0.35 + Covered * 0.3, 0),
            6.7 + Covered * 2.1,
            math.sin(Time * 0.2) * 1.6,
            2.6,
            Covered
        )
    end
end

local function Icon(Parent: Instance, Kind: string): ()
    if Kind == "Snow" then
        Kit.Flake(Parent, 36, 36, 46, Kit.Colors.Ice, 2)

        return
    end

    if Kind == "Clear" then
        Kit.Glow(Parent, 36, 36, 30, Kit.Colors.Amber, 0.8, 1)
        Kit.Round(Kit.Frame(Parent, 21, 21, 30, 30, Kit.Colors.Amber, 2), 15)

        return
    end

    if Kind == "Cloud" then
        for _, v: {number} in {{12, 32, 24}, {24, 18, 32}, {40, 30, 24}} do
            Kit.Round(Kit.Frame(Parent, v[1], v[2], v[3], v[3], Color3.fromRGB(206, 218, 236), 2), v[3] / 2)
        end

        Kit.Round(Kit.Frame(Parent, 16, 38, 44, 18, Color3.fromRGB(206, 218, 236), 2), 9)

        return
    end

    for Index: number, Length: number in {40, 50, 32} do
        Kit.Round(Kit.Frame(Parent, 12 + Index % 2 * 6, 8 + Index * 14, Length, 7, Kit.Colors.Ice, 2), 3)
    end
end

function Scenes.Weather(Parent: Instance, Store: Instance, Forecasts: {any}): any
    local Scene: Frame = Fill(Parent, 1)
    Scene.BackgroundColor3 = Kit.Colors.White
    Kit.Shade(Scene, Color3.fromRGB(14, 40, 92), Color3.fromRGB(74, 130, 190), 90)
    Kit.Glow(Scene, 960, 300, 620, Kit.Colors.Ice, 0.4, 1)
    local BackSnow: (Time: number) -> () = Kit.Snowfall(Scene, Kit.Width, Kit.Height, 26, 9, 2)

    local MapView: ViewportFrame, MapWorld: WorldModel, MapCamera: Camera = Scenery.View(
        Scene,
        3,
        Color3.fromRGB(150, 156, 184),
        Color3.fromRGB(255, 238, 220),
        Vector3.new(0.5, -0.8, 0.4)
    )
    MapView.Position = UDim2.fromOffset(420, 40)
    MapView.Size = UDim2.fromOffset(1020, 580)
    Scenery.Prop(MapWorld, Store, "Map", CFrame.new(0, 0, 0), 1.75)
    MapCamera.CFrame = CFrame.lookAt(Vector3.new(0, 12, -17.5), Vector3.new(0.2, 0.1, 0))
    local Clouds: (Time: number) -> () = Scenery.Clouds(MapWorld)

    local _, World: WorldModel, Camera: Camera = Scenery.View(
        Scene,
        5,
        Color3.fromRGB(150, 150, 172),
        Color3.fromRGB(255, 226, 200),
        Vector3.new(0.4, -0.5, 0.9)
    )
    local Pip: any = Puppet.new("Pip", Store, World)
    Scenery.Aim(Camera, Vector3.new(-4.1, 0.1, 0), 9.6, -1.4, 0.5, 1)

    local Chips: {{Object: Frame, Scale: UIScale}} = {}
    local Sets: {{Frame}} = {}
    for Index: number, Forecast: any in Forecasts do
        Sets[Index] = {}
        for Place: number, v: any in Forecast.Places do
            local Chip: Frame = Kit.Frame(Scene, Spots[Place].X, Spots[Place].Y, 268, 84, Kit.Colors.Night, 6)
            Chip.AnchorPoint = Vector2.new(0.5, 0.5)
            Chip.BackgroundTransparency = 0.08
            Kit.Round(Chip, 14)
            Kit.Make("UIStroke", Chip, {Color = Kit.Colors.Ice, Thickness = 3, Transparency = 0.3})
            Icon(Kit.Frame(Chip, 4, 6, 72, 72, nil, 2), v.Sky)

            local Name: TextLabel = Kit.Text(Chip, 82, 6, 184, 34, 29, Kit.Fonts.Body, Kit.Colors.Ice, 2)
            Name.Text = v.Name
            local Low: TextLabel = Kit.Text(Chip, 82, 34, 184, 48, 46, Kit.Fonts.Narrow, Kit.Colors.White, 2)
            Low.Text = `{v.Low} {Degree}C`
            table.insert(Sets[Index], Chip)
            Chips[Chip] = {Object = Chip, Scale = Kit.Make("UIScale", Chip, {Scale = 1})}
        end
    end

    return function(Shown: boolean, Time: number, DeltaTime: number, Index: number, Elapsed: number, Speech: Speech?)
        Scene.Visible = Shown
        if not Shown then
            return
        end

        BackSnow(Time)
        Clouds(Time)
        for Set: number, List: {Frame} in Sets do
            for Place: number, Chip: Frame in List do
                local Alpha: number = (Elapsed - 1.4 - Place * 0.5) / 0.4
                Chip.Visible = Set == Index and Alpha > 0
                if Chip.Visible then
                    Chips[Chip].Scale.Scale = math.max(Kit.Pop(Alpha), 0.01)
                end
            end
        end

        local Open: number, Round: number = 0, 0
        if Speech then
            Open, Round = Puppet.Listen(Speech.Text, Speech.Progress)
        end

        Pip:Pose(CFrame.Angles(0, 0.3, 0), Time, DeltaTime, Open, Round, 0, math.noise(Time * 0.3, 5) > -0.1 and 1 or 0)
    end
end

function Scenes.Advert(Parent: Instance, Store: Instance): any
    local Scene: Frame = Fill(Parent, 1)
    Scene.BackgroundColor3 = Kit.Colors.White
    local Shade: UIGradient = Kit.Shade(Scene, Kit.Colors.White, Kit.Colors.White, 60)
    local Rays: {Frame} = {}
    for Index = 1, 9 do
        Rays[Index] = Kit.Make("Frame", Scene, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(400, 330),
            Size = UDim2.fromOffset(112, 2600),
            BackgroundColor3 = Kit.Colors.White,
            BackgroundTransparency = 0.86,
            ZIndex = 1
        })
    end

    Kit.Glow(Scene, 400, 330, 380, Kit.Colors.White, 0.9, 2)
    local View: ViewportFrame, World: WorldModel, Camera: Camera = Scenery.View(
        Scene,
        3,
        Color3.fromRGB(160, 156, 166),
        Color3.fromRGB(255, 236, 214),
        Vector3.new(0.5, -0.7, 0.7)
    )
    View.Position = UDim2.fromOffset(40, 20)
    View.Size = UDim2.fromOffset(720, 620)
    Scenery.Aim(Camera, Vector3.new(0, 0, 0), 5.6, 0, 1.4, 0)

    local Label: Frame = Kit.Frame(Scene, 40, 34, 158, 56, Kit.Colors.Night, 5)
    Kit.Round(Label, 10)
    local LabelText: TextLabel = Kit.Text(Label, 0, 0, 158, 56, 40, Kit.Fonts.Narrow, Kit.Colors.White, 1)
    LabelText.TextXAlignment = Enum.TextXAlignment.Center
    LabelText.Text = "ADVERT"

    local Product: TextLabel = Kit.Text(Scene, 770, 70, 640, 250, 100, Kit.Fonts.Heavy, Kit.Colors.White, 5)
    Product.TextWrapped = true
    Product.LineHeight = 0.9
    Product.TextYAlignment = Enum.TextYAlignment.Bottom
    Kit.Make("UIStroke", Product, {Color = Kit.Colors.Night, Thickness = 5, Transparency = 0.2})
    local Slogan: TextLabel = Kit.Text(Scene, 774, 336, 620, 120, 52, Kit.Fonts.Body, Kit.Colors.White, 5)
    Slogan.TextWrapped = true
    Slogan.TextYAlignment = Enum.TextYAlignment.Top

    local Badge: Frame = Kit.Frame(Scene, 1080, 548, 600, 92, Kit.Colors.Amber, 6)
    Badge.AnchorPoint = Vector2.new(0.5, 0.5)
    Kit.Round(Badge, 20)
    local Price: TextLabel = Kit.Text(Badge, 0, 0, 600, 92, 54, Kit.Fonts.Narrow, Kit.Colors.Night, 1)
    Price.TextXAlignment = Enum.TextXAlignment.Center

    local Caption: Frame = Kit.Frame(Scene, 0, 672, Kit.Width, 128, Kit.Colors.Night, 7)
    Caption.BackgroundTransparency = 0.1
    local Words: TextLabel = Kit.Text(Caption, 60, 0, Kit.Width - 120, 128, 48, Kit.Fonts.Body, Kit.Colors.White, 1)
    Words.TextWrapped = true
    Words.TextXAlignment = Enum.TextXAlignment.Center

    local Props: {[string]: Model} = {}
    local Current: string = ""

    return function(Shown: boolean, Time: number, Elapsed: number, Advert: any, Subtitle: string)
        Scene.Visible = Shown
        if not Shown then
            return
        end

        if Current ~= Advert.Picture then
            if Props[Current] then
                Props[Current].Parent = nil
            end

            Current = Advert.Picture
            if not Props[Current] then
                Props[Current] = Store:FindFirstChild(Current):Clone()
            end

            Props[Current].Parent = World
            Shade.Color =
                ColorSequence.new(Advert.Tint:Lerp(Kit.Colors.White, 0.18), Advert.Tint:Lerp(Kit.Colors.Night, 0.35))
            Product.Text = Advert.Product
            Slogan.Text = Advert.Slogan
            Price.Text = Advert.Price
        end

        for Index: number, v: Frame in Rays do
            v.Rotation = Index * 20 + Time * 12
        end

        local Arrive: number = Kit.Pop(Elapsed / 0.7)
        Props[Current]:PivotTo(
            CFrame.new(0, (1 - Arrive) * -5 + math.sin(Time * 2) * 0.1, 0) * CFrame.Angles(0, Time * 1.1, 0)
        )
        Product.Position = UDim2.fromOffset(770 + (1 - Kit.Rise((Elapsed - 0.5) / 0.5)) * 800, 70)
        Slogan.TextTransparency = 1 - Kit.Ease((Elapsed - 1.3) / 0.5)
        Badge.Rotation = -4 + math.sin(Time * 3) * 2.5
        Badge.Position = UDim2.fromOffset(1080, 548 + (1 - Kit.Pop((Elapsed - 2.4) / 0.5)) * 400)
        if Words.Text ~= Subtitle then
            Words.Text = Subtitle
        end
    end
end

return Scenes