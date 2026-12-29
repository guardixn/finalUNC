local AssetService: AssetService = game:GetService("AssetService")
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

type Asset = {
    Name: string,
    Mesh: number,
    Texture: number,
    Size: Vector3,
    Offset: Vector3
}

local SledTurn: number = 0.9
local Assets: {[string]: {Asset}} = {
    Alarm = {
        {
            Name = "Body",
            Mesh = 137809165167753,
            Texture = 131266560800264,
            Size = Vector3.new(2.943, 4, 2.466),
            Offset = Vector3.new(0.009048, -0.003342, 0.003448)
        }
    },
    BakedApple = {
        {
            Name = "Body",
            Mesh = 120802702429547,
            Texture = 128235042544096,
            Size = Vector3.new(4, 3.287, 4),
            Offset = Vector3.new(0.004826, -0.001648, 0.003754)
        }
    },
    Ball = {
        {
            Name = "Body",
            Mesh = 97800433627791,
            Texture = 134005518100231,
            Size = Vector3.new(4, 3.627, 3.821),
            Offset = Vector3.new(0.004057, -0.004532, 0.001923)
        }
    },
    Balloon = {
        {
            Name = "Body",
            Mesh = 99114951111337,
            Texture = 90762384233123,
            Size = Vector3.new(2.882, 4, 2.849),
            Offset = Vector3.new(0.004238, -0.004089, 0.007019)
        }
    },
    Bear = {
        {
            Name = "Head",
            Mesh = 81216319588828,
            Texture = 97626892250108,
            Size = Vector3.new(3.118, 2.706, 3.333),
            Offset = Vector3.new(0.01543, 1.639, -0.2088)
        },
        {
            Name = "Body",
            Mesh = 96400289475909,
            Texture = 123057638980264,
            Size = Vector3.new(4.522, 3.983, 3.658),
            Offset = Vector3.new(0.007917, -1.017, 0.06552)
        }
    },
    Bee = {
        {
            Name = "Body",
            Mesh = 94530945716095,
            Texture = 134022749187837,
            Size = Vector3.new(4, 3.516, 2.519),
            Offset = Vector3.new(0.01006, -0.004822, 0.004395)
        }
    },
    Bell = {
        {
            Name = "Body",
            Mesh = 103062876060527,
            Texture = 99389357475170,
            Size = Vector3.new(4, 3.995, 2.033),
            Offset = Vector3.new(0.007782, -0.001038, 0.003387)
        }
    },
    BellHat = {
        {
            Name = "Body",
            Mesh = 140085024382321,
            Texture = 81739487793883,
            Size = Vector3.new(4, 2.887, 1.98),
            Offset = Vector3.new(0.003675, -0.005737, 0.001709)
        }
    },
    Bunny = {
        {
            Name = "Body",
            Mesh = 140177815056681,
            Texture = 137067832389898,
            Size = Vector3.new(1.898, 4, 3.116),
            Offset = Vector3.new(0.004562, -0.003235, 0.007233)
        }
    },
    Byte = {
        {
            Name = "Head",
            Mesh = 97789377166230,
            Texture = 85973149166665,
            Size = Vector3.new(4, 5.673, 2.527),
            Offset = Vector3.new(0.01155, -0.009918, 0.009155)
        },
        {
            Name = "Body",
            Mesh = 91966770037857,
            Texture = 115435493699517,
            Size = Vector3.new(3.343, 2.022, 1.93),
            Offset = Vector3.new(0.00757, -1.469, -0.06363)
        }
    },
    Cabinet = {
        {
            Name = "Body",
            Mesh = 118631593953783,
            Texture = 92586700591536,
            Size = Vector3.new(2.584, 4, 2.098),
            Offset = Vector3.new(0.004668, -0.004761, 0.005188)
        }
    },
    Cake = {
        {
            Name = "Body",
            Mesh = 81978220736528,
            Texture = 131121756975960,
            Size = Vector3.new(4, 3.889, 3.999),
            Offset = Vector3.new(0.005707, -0.01794, 0.004974)
        }
    },
    Cat = {
        {
            Name = "Body",
            Mesh = 96516904818073,
            Texture = 124339632927234,
            Size = Vector3.new(2.682, 4, 2.576),
            Offset = Vector3.new(0.03084, -0.001312, 0.01578)
        }
    },
    Chest = {
        {
            Name = "Body",
            Mesh = 137938831092242,
            Texture = 83460171510206,
            Size = Vector3.new(3.383, 4, 2.515),
            Offset = Vector3.new(0.04618, 0.004761, 0.0047)
        }
    },
    Clock = {
        {
            Name = "Body",
            Mesh = 135866632067633,
            Texture = 93881588031420,
            Size = Vector3.new(3.483, 4, 2.277),
            Offset = Vector3.new(0.003542, -0.002686, 0.00769)
        }
    },
    CoffeePot = {
        {
            Name = "Body",
            Mesh = 94888140530411,
            Texture = 94652324976091,
            Size = Vector3.new(4, 3.657, 3.547),
            Offset = Vector3.new(-0.0007553, -0.01105, 0.02609)
        }
    },
    Computer = {
        {
            Name = "Body",
            Mesh = 140539320800154,
            Texture = 115524949084321,
            Size = Vector3.new(3.216, 3.639, 4),
            Offset = Vector3.new(-0.002423, -0.003586, 0.004608)
        }
    },
    CookieJar = {
        {
            Name = "Body",
            Mesh = 88420988568497,
            Texture = 114057008342282,
            Size = Vector3.new(2.621, 4, 2.64),
            Offset = Vector3.new(0.005234, -0.005737, 0.006287)
        }
    },
    Cookies = {
        {
            Name = "Body",
            Mesh = 76394800585550,
            Texture = 133119225897381,
            Size = Vector3.new(4, 3.425, 3.994),
            Offset = Vector3.new(-0.0003, 0.0002, -0.006)
        }
    },
    Crow = {
        {
            Name = "Body",
            Mesh = 95692890207250,
            Texture = 90373410280798,
            Size = Vector3.new(2.301, 4, 3.423),
            Offset = Vector3.new(0.005526, -0.002808, -0.001648)
        }
    },
    Crumb = {
        {
            Name = "Head",
            Mesh = 79892272267144,
            Texture = 131968160751209,
            Size = Vector3.new(2.701, 1.646, 2.602),
            Offset = Vector3.new(0.007299, 2.171, 0.01031)
        },
        {
            Name = "Body",
            Mesh = 92053194576357,
            Texture = 103003744778110,
            Size = Vector3.new(3.616, 4.599, 1.611),
            Offset = Vector3.new(0.009686, -0.7061, 0.01077)
        }
    },
    Curling = {
        {
            Name = "Body",
            Mesh = 132628674252201,
            Texture = 121427565923915,
            Size = Vector3.new(3.51, 4, 2.562),
            Offset = Vector3.new(0.005779, -0.00592, 0.004181)
        }
    },
    Dash = {
        {
            Name = "Head",
            Mesh = 138469546394647,
            Texture = 109482661290261,
            Size = Vector3.new(4, 3.179, 3.174),
            Offset = Vector3.new(0.00915, 0.7111, 0.005341)
        },
        {
            Name = "Body",
            Mesh = 81493477250319,
            Texture = 118303909769568,
            Size = Vector3.new(3.695, 1.795, 2.825),
            Offset = Vector3.new(0.008095, -1.419, 0.09662)
        }
    },
    Deer = {
        {
            Name = "Body",
            Mesh = 94723303877749,
            Texture = 131804956908479,
            Size = Vector3.new(2.329, 4, 3.228),
            Offset = Vector3.zero
        }
    },
    Dice = {
        {
            Name = "Body",
            Mesh = 84776811179054,
            Texture = 108922584713209,
            Size = Vector3.new(3.447, 4, 2.305),
            Offset = Vector3.new(0.005711, -0.002563, 0.009644)
        }
    },
    Dog = {
        {
            Name = "Body",
            Mesh = 74105462870022,
            Texture = 136751082883789,
            Size = Vector3.new(2.609, 4, 3.512),
            Offset = Vector3.new(0.006029, -0.005463, 0.01474)
        }
    },
    Duck = {
        {
            Name = "Body",
            Mesh = 85201590240878,
            Texture = 76744191350931,
            Size = Vector3.new(2.363, 2.683, 4),
            Offset = Vector3.new(0.005455, 0.001709, 0.002197)
        }
    },
    EarMuffs = {
        {
            Name = "Body",
            Mesh = 139583584241638,
            Texture = 104214985166026,
            Size = Vector3.new(4, 3.906, 2.24),
            Offset = Vector3.new(0.00317, 0.004822, 0.004395)
        }
    },
    Elf = {
        {
            Name = "Head",
            Mesh = 92256951479517,
            Texture = 97014330364377,
            Size = Vector3.new(3.615, 3.019, 2.971),
            Offset = Vector3.new(0.002301, 1.483, 0.007393)
        },
        {
            Name = "Body",
            Mesh = 74418489640020,
            Texture = 135933628802256,
            Size = Vector3.new(3.528, 3.267, 2.412),
            Offset = Vector3.new(0.009952, -1.374, -0.02637)
        }
    },
    Fish = {
        {
            Name = "Body",
            Mesh = 77856381259975,
            Texture = 89161429337862,
            Size = Vector3.new(3.973, 3.064, 4),
            Offset = Vector3.new(0.007232, -0.009186, 0.003235)
        }
    },
    Frog = {
        {
            Name = "Body",
            Mesh = 136814443140943,
            Texture = 125156216020522,
            Size = Vector3.new(4, 3.634, 3.752),
            Offset = Vector3.new(0.001159, -0.0009766, 0.00296)
        }
    },
    Gingerbread = {
        {
            Name = "Body",
            Mesh = 128908426920884,
            Texture = 98898256470981,
            Size = Vector3.new(4, 3.242, 2.867),
            Offset = Vector3.new(0.01791, -0.003891, 0.00593)
        }
    },
    Goose = {
        {
            Name = "Body",
            Mesh = 104343371026174,
            Texture = 93236496683583,
            Size = Vector3.new(1.967, 4, 3.049),
            Offset = Vector3.new(0.003132, -0.004517, 0.01267)
        }
    },
    Hoot = {
        {
            Name = "Head",
            Mesh = 88728031790564,
            Texture = 130561691595805,
            Size = Vector3.new(3.849, 3.331, 3.84),
            Offset = Vector3.new(0.01565, 1.331, 0.01697)
        },
        {
            Name = "Body",
            Mesh = 98099624397283,
            Texture = 128025687227632,
            Size = Vector3.new(3.594, 3.772, 3.332),
            Offset = Vector3.new(0.007192, -1.118, 0.2257)
        }
    },
    Hotel = {
        {
            Name = "Body",
            Mesh = 88751703765952,
            Texture = 125039701653975,
            Size = Vector3.new(3.808, 2.706, 4),
            Offset = Vector3.new(0.002037, -0.01831, 0.011)
        }
    },
    House = {
        {
            Name = "Body",
            Mesh = 71548571049057,
            Texture = 98683270472903,
            Size = Vector3.new(4, 3.223, 3.06),
            Offset = Vector3.new(0.01163, -0.01476, -0.002319)
        }
    },
    IcePop = {
        {
            Name = "Body",
            Mesh = 138783698262330,
            Texture = 115762037600865,
            Size = Vector3.new(1.702, 4, 0.7116),
            Offset = Vector3.new(0.00459, -0.001587, 0.004456)
        }
    },
    Jar = {
        {
            Name = "Body",
            Mesh = 122449532509690,
            Texture = 97530050853197,
            Size = Vector3.new(2.69, 4, 2.678),
            Offset = Vector3.new(0, -0.005295, 0.004364)
        }
    },
    Letters = {
        {
            Name = "Body",
            Mesh = 112074956703780,
            Texture = 105151381150543,
            Size = Vector3.new(4, 3.647, 3.895),
            Offset = Vector3.new(0.01045, -0.01166, -0.002838)
        }
    },
    Lightning = {
        {
            Name = "Body",
            Mesh = 80622077827105,
            Texture = 86801392221555,
            Size = Vector3.new(3.727, 4, 3.126),
            Offset = Vector3.new(0.006666, -0.007751, 0.006287)
        }
    },
    Logbook = {
        {
            Name = "Body",
            Mesh = 133293583849201,
            Texture = 113231612590427,
            Size = Vector3.new(4, 1.019, 3.116),
            Offset = Vector3.new(0.004128, -0.0007935, 0.004608)
        }
    },
    Magnifier = {
        {
            Name = "Body",
            Mesh = 110687540284603,
            Texture = 94516603553702,
            Size = Vector3.new(3.411, 4, 2.127),
            Offset = Vector3.new(0.01019, -0.005249, 0.002747)
        }
    },
    Map = {
        {
            Name = "Body",
            Mesh = 82652884561072,
            Texture = 96451957832742,
            Size = Vector3.new(5.548, 5, 5.136),
            Offset = Vector3.new(0.00758, -0.01099, 0.01495)
        }
    },
    Mittens = {
        {
            Name = "Body",
            Mesh = 117706278197570,
            Texture = 87415676901410,
            Size = Vector3.new(4, 3.07, 1.691),
            Offset = Vector3.new(0.005058, -0.005142, -0.005829)
        }
    },
    Moon = {
        {
            Name = "Body",
            Mesh = 111288974296661,
            Texture = 77603446551718,
            Size = Vector3.new(3.951, 4, 3.959),
            Offset = Vector3.new(0.002942, -0.001343, 0.003845)
        }
    },
    Moose = {
        {
            Name = "Body",
            Mesh = 89599288738587,
            Texture = 129228060315789,
            Size = Vector3.new(3.092, 4, 3.557),
            Offset = Vector3.new(0.004329, -0.007278, 0.01033)
        }
    },
    Mountain = {
        {
            Name = "Body",
            Mesh = 91520882645203,
            Texture = 72945356178332,
            Size = Vector3.new(3.995, 4.29, 4),
            Offset = Vector3.new(0.007151, -0.006271, 0.003754)
        }
    },
    Mousse = {
        {
            Name = "Body",
            Mesh = 83947691347461,
            Texture = 138402004849059,
            Size = Vector3.new(2.962, 4, 1.141),
            Offset = Vector3.new(0.005678, -0.002457, 0.007538)
        }
    },
    Mug = {
        {
            Name = "Body",
            Mesh = 85078820055309,
            Texture = 102752363740685,
            Size = Vector3.new(4, 3.679, 2.652),
            Offset = Vector3.new(-0.009631, -0.006592, -0.002908)
        }
    },
    Nibble = {
        {
            Name = "Head",
            Mesh = 108556088704118,
            Texture = 80190760195342,
            Size = Vector3.new(4, 2.449, 2.58),
            Offset = Vector3.new(0.006718, 0.7425, -0.2395)
        },
        {
            Name = "Body",
            Mesh = 75785968456012,
            Texture = 117653920766768,
            Size = Vector3.new(2.906, 1.642, 2.519),
            Offset = Vector3.new(0.006008, -1.157, 0.2826)
        }
    },
    Octopus = {
        {
            Name = "Body",
            Mesh = 119402004987097,
            Texture = 78941404112710,
            Size = Vector3.new(4, 2.611, 3.935),
            Offset = Vector3.new(0.004097, -0.1339, 0.01248)
        }
    },
    OldMouse = {
        {
            Name = "Body",
            Mesh = 137785098056885,
            Texture = 86308037611272,
            Size = Vector3.new(4, 1.811, 3.255),
            Offset = Vector3.new(0.001564, -0.006897, 0.003113)
        }
    },
    OldTree = {
        {
            Name = "Body",
            Mesh = 78386347517989,
            Texture = 134502766416585,
            Size = Vector3.new(2.905, 4, 2.938),
            Offset = Vector3.new(-0.003109, -0.01526, -0.01575)
        }
    },
    Otter = {
        {
            Name = "Body",
            Mesh = 97241795024730,
            Texture = 122525687326266,
            Size = Vector3.new(4, 3.091, 2.3),
            Offset = Vector3.new(0.007084, -0.006531, 0.01276)
        }
    },
    Owl = {
        {
            Name = "Body",
            Mesh = 115623802928688,
            Texture = 105610276507639,
            Size = Vector3.new(3.785, 4, 3.013),
            Offset = Vector3.new(0.01325, -0.003922, 0.003435)
        }
    },
    Pancakes = {
        {
            Name = "Body",
            Mesh = 88053530905104,
            Texture = 113601075886285,
            Size = Vector3.new(4, 2.776, 3.293),
            Offset = Vector3.new(-0.005739, -0.007935, 0.01169)
        }
    },
    Parcel = {
        {
            Name = "Body",
            Mesh = 97102331382709,
            Texture = 91801942967521,
            Size = Vector3.new(3.088, 4, 3.081),
            Offset = Vector3.new(0.006437, -0.008179, 0.00415)
        }
    },
    Penguin = {
        {
            Name = "Body",
            Mesh = 137026016100965,
            Texture = 121710267113940,
            Size = Vector3.new(4, 5.262, 3.957),
            Offset = Vector3.new(0.007902, -0.01001, 0.005414)
        },
        {
            Name = "LeftWing",
            Mesh = 101090875374740,
            Texture = 138447525711773,
            Size = Vector3.new(0.8905, 1.24, 0.6035),
            Offset = Vector3.new(-1.226, -1.267, 0.0148)
        },
        {
            Name = "RightWing",
            Mesh = 114003333754026,
            Texture = 140497606868486,
            Size = Vector3.new(0.896, 1.239, 0.6022),
            Offset = Vector3.new(1.239, -1.267, 0.01335)
        }
    },
    Piano = {
        {
            Name = "Body",
            Mesh = 116474014045344,
            Texture = 103477942734267,
            Size = Vector3.new(3.841, 4, 3.79),
            Offset = Vector3.new(0.005263, -0.004562, 0.002502)
        },
        {
            Name = "Body",
            Mesh = 84481116059816,
            Texture = 107777951992979,
            Size = Vector3.new(3.494, 4, 3.834),
            Offset = Vector3.new(0.01846, -0.009033, 0)
        }
    },
    Pine1 = {
        {
            Name = "Body",
            Mesh = 78467942975330,
            Texture = 94676570293188,
            Size = Vector3.new(1.879, 4, 1.858),
            Offset = Vector3.new(0, 0, 0)
        }
    },
    Pine2 = {
        {
            Name = "Body",
            Mesh = 94351691728102,
            Texture = 75292677549717,
            Size = Vector3.new(2.702, 4, 2.503),
            Offset = Vector3.new(0, 0, 0)
        }
    },
    Pine3 = {
        {
            Name = "Body",
            Mesh = 88128599633745,
            Texture = 116950718168546,
            Size = Vector3.new(2.606, 4, 2.615),
            Offset = Vector3.new(0, 0, 0)
        }
    },
    Plow = {
        {
            Name = "Body",
            Mesh = 89787361840615,
            Texture = 84582296624444,
            Size = Vector3.new(2.708, 3.092, 4),
            Offset = Vector3.new(0.004656, 0.002182, -0.009155)
        }
    },
    Popcorn = {
        {
            Name = "Body",
            Mesh = 100456739721972,
            Texture = 71637113018057,
            Size = Vector3.new(4, 2.632, 3.721),
            Offset = Vector3.new(0.004345, -0.0009766, 0.007812)
        }
    },
    Reindeer = {
        {
            Name = "Body",
            Mesh = 131162715695486,
            Texture = 118489939762036,
            Size = Vector3.new(3.27, 4, 3.337),
            Offset = Vector3.new(0, -0.00502, -0.003601)
        }
    },
    Robot = {
        {
            Name = "Body",
            Mesh = 100519170526437,
            Texture = 117453064504038,
            Size = Vector3.new(2.709, 4, 2.698),
            Offset = Vector3.new(0.004646, -0.008987, 0)
        }
    },
    Rocket = {
        {
            Name = "Body",
            Mesh = 126302156620570,
            Texture = 131605604008152,
            Size = Vector3.new(3.07, 4, 3.068),
            Offset = Vector3.new(0.005445, -0.006104, 0.002197)
        }
    },
    Rover = {
        {
            Name = "Body",
            Mesh = 137629668744593,
            Texture = 119220708234729,
            Size = Vector3.new(2.793, 4, 3.164),
            Offset = Vector3.new(-0.002449, -0.00708, 0.007172)
        }
    },
    Saturn = {
        {
            Name = "Body",
            Mesh = 109220447352480,
            Texture = 139938467168177,
            Size = Vector3.new(4, 2.458, 3.984),
            Offset = Vector3.new(0.004048, -0.006775, 0.01059)
        }
    },
    Scarf = {
        {
            Name = "Body",
            Mesh = 85092996277982,
            Texture = 132253182276216,
            Size = Vector3.new(4, 2.138, 3.684),
            Offset = Vector3.new(0.008926, -0.00769, 0.01031)
        }
    },
    Seahorse = {
        {
            Name = "Body",
            Mesh = 83039073977773,
            Texture = 111710155170408,
            Size = Vector3.new(3.033, 4, 2.064),
            Offset = Vector3.new(0.002247, -0.001587, 0.0144)
        }
    },
    Servers = {
        {
            Name = "Body",
            Mesh = 71211754565576,
            Texture = 78849455471476,
            Size = Vector3.new(4, 1.769, 2.143),
            Offset = Vector3.new(0.003984, 0.0002441, -0.002319)
        }
    },
    Shark = {
        {
            Name = "Body",
            Mesh = 123715798831979,
            Texture = 97115657176886,
            Size = Vector3.new(3.482, 4, 3.304),
            Offset = Vector3.new(0.004192, -0.01111, 0.0001831)
        }
    },
    Shell = {
        {
            Name = "Head",
            Mesh = 84909560818958,
            Texture = 124877663507403,
            Size = Vector3.new(2.606, 3.897, 2.204),
            Offset = Vector3.new(0.005936, -0.004364, -0.8919)
        },
        {
            Name = "Body",
            Mesh = 77320269373548,
            Texture = 79403859257128,
            Size = Vector3.new(2.849, 2.765, 3.859),
            Offset = Vector3.new(0.001995, -0.5647, 0.0766)
        }
    },
    Shovel = {
        {
            Name = "Body",
            Mesh = 101033504209040,
            Texture = 87025069776115,
            Size = Vector3.new(1.364, 0.5317, 4),
            Offset = Vector3.new(0.0058, -0.006805, 0.003693)
        }
    },
    Sled = {
        {
            Name = "Body",
            Mesh = 70810021964557,
            Texture = 98599612810600,
            Size = Vector3.new(1.9, 1.497, 4),
            Offset = Vector3.new(0.00313, -0.003235, 0.007144)
        }
    },
    Sleigh = {
        {
            Name = "Body",
            Mesh = 112165210875350,
            Texture = 120747034993769,
            Size = Vector3.new(1.877, 2.891, 4),
            Offset = Vector3.new(0.004452, 0.002075, 0.008148)
        }
    },
    Snail = {
        {
            Name = "Body",
            Mesh = 135193489498174,
            Texture = 120154521145805,
            Size = Vector3.new(2.693, 2.426, 4),
            Offset = Vector3.new(0.00506, -0.003235, 0.01166)
        }
    },
    Snowflake = {
        {
            Name = "Body",
            Mesh = 108024938477718,
            Texture = 95043034225696,
            Size = Vector3.new(3.587, 4, 1.603),
            Offset = Vector3.new(0.008, -0.003296, 0.02036)
        }
    },
    Snowman = {
        {
            Name = "Head",
            Mesh = 112684691836758,
            Texture = 117213532592283,
            Size = Vector3.new(2.459, 2.088, 2.245),
            Offset = Vector3.new(-0.2147, 1.073, -0.1802)
        },
        {
            Name = "Body",
            Mesh = 120670373570942,
            Texture = 106920745398589,
            Size = Vector3.new(4, 4.186, 2.793),
            Offset = Vector3.new(0.00771, -0.04141, 0.004004)
        }
    },
    Socks = {
        {
            Name = "Body",
            Mesh = 136225273484552,
            Texture = 138713874743100,
            Size = Vector3.new(3.741, 4, 2.718),
            Offset = Vector3.new(0.005608, 0, -0.001585)
        }
    },
    Sofa = {
        {
            Name = "Body",
            Mesh = 76523075043069,
            Texture = 128721308416496,
            Size = Vector3.new(4, 2.27, 2.332),
            Offset = Vector3.new(0.002815, 0, 0)
        }
    },
    SoupPot = {
        {
            Name = "Body",
            Mesh = 77046270349804,
            Texture = 113776589076846,
            Size = Vector3.new(3.196, 4, 2.391),
            Offset = Vector3.new(0.003082, -0.008179, 0.00296)
        }
    },
    Squirrel = {
        {
            Name = "Body",
            Mesh = 82444068854377,
            Texture = 116056523735303,
            Size = Vector3.new(3.222, 3.787, 4),
            Offset = Vector3.new(0.002752, 0.002167, 0)
        }
    },
    Station = {
        {
            Name = "Body",
            Mesh = 130310194782215,
            Texture = 139763620512243,
            Size = Vector3.new(4, 3.934, 1.121),
            Offset = Vector3.new(0.0047, -0.004272, 0.004395)
        }
    },
    Sun = {
        {
            Name = "Body",
            Mesh = 95626489899572,
            Texture = 131243114027793,
            Size = Vector3.new(4, 3.983, 2.445),
            Offset = Vector3.new(-0.0004101, -0.004944, 0.007935)
        }
    },
    Tern = {
        {
            Name = "Body",
            Mesh = 76847372966152,
            Texture = 138977047770263,
            Size = Vector3.new(4, 2.899, 2.9),
            Offset = Vector3.new(0.003967, -0.002197, 0.002014)
        }
    },
    Thermometer = {
        {
            Name = "Body",
            Mesh = 114239020331712,
            Texture = 82785567561192,
            Size = Vector3.new(2.366, 4, 0.7226),
            Offset = Vector3.new(0.003016, -0.002686, 0.0065)
        }
    },
    Thimble = {
        {
            Name = "Head",
            Mesh = 75812656575298,
            Texture = 115500851303235,
            Size = Vector3.new(3.869, 3.104, 2.836),
            Offset = Vector3.new(0.01435, 0.377, -0.3813)
        },
        {
            Name = "Body",
            Mesh = 107183945526032,
            Texture = 121869972933114,
            Size = Vector3.new(3.844, 6, 3.544),
            Offset = Vector3.new(0.001652, -0.01022, 0.0499)
        }
    },
    Train = {
        {
            Name = "Body",
            Mesh = 114771976144046,
            Texture = 108918595428660,
            Size = Vector3.new(2.507, 3.569, 4),
            Offset = Vector3.new(0.005159, -0.01405, 0.001953)
        }
    },
    Trophy = {
        {
            Name = "Body",
            Mesh = 133696221643177,
            Texture = 80014319971739,
            Size = Vector3.new(2.779, 4, 2.212),
            Offset = Vector3.new(0.008097, -0.005981, 0.005981)
        }
    },
    Umbrella = {
        {
            Name = "Body",
            Mesh = 125331008059312,
            Texture = 107842241474223,
            Size = Vector3.new(3.988, 2.89, 4),
            Offset = Vector3.new(0.006524, 0.0009766, 0.0008545)
        }
    },
    Venus = {
        {
            Name = "Body",
            Mesh = 115978046640405,
            Texture = 96625963342054,
            Size = Vector3.new(4, 3.865, 3.647),
            Offset = Vector3.new(0.005095, -0.005249, 0.008575)
        }
    },
    Whale = {
        {
            Name = "Body",
            Mesh = 84631625434738,
            Texture = 134191286231024,
            Size = Vector3.new(4, 3.312, 3.99),
            Offset = Vector3.new(0.0004959, -0.009216, 0.008301)
        }
    },
    YardSnowman = {
        {
            Name = "Body",
            Mesh = 110029194047094,
            Texture = 108177042133740,
            Size = Vector3.new(3.475, 4, 2.738),
            Offset = Vector3.zero
        }
    },
    Yarn = {
        {
            Name = "Body",
            Mesh = 90009357743007,
            Texture = 107053359138886,
            Size = Vector3.new(4, 3.959, 3.31),
            Offset = Vector3.new(-0.007072, -0.005249, 0.005707)
        }
    },
    Yeti = {
        {
            Name = "Body",
            Mesh = 118109925508526,
            Texture = 89451742602170,
            Size = Vector3.new(3.229, 4, 3.163),
            Offset = Vector3.new(-0.001274, 0.01416, 0.01565)
        }
    }
}

local function BuildGlobe(Screens: any, Store: Instance): ()
    local Globe: Model = Instance.new("Model")
    Globe.Name = "Globe"
    for Index: number, v: Vector3 in {Vector3.new(0.7, 3, -1.65), Vector3.new(0.3, 2.5, -1.2)} do
        local Base: Part = Screens.Block(
            Globe,
            "Base",
            "Walnut",
            Vector3.new(v.X, v.Y, v.Y),
            CFrame.new(0, v.Z, 0) * CFrame.Angles(0, 0, math.pi / 2)
        )
        Base.Shape = Enum.PartType.Cylinder
        Base.Color = Index == 1 and Color3.fromRGB(128, 76, 44) or Color3.fromRGB(196, 146, 74)
    end

    local Ground: Part = Screens.Block(Globe, "Ground", "Paper", Vector3.new(2.5, 0.9, 2.5), CFrame.new(0, -0.75, 0))
    Ground.Color = Color3.fromRGB(240, 246, 255)
    local Dome: SpecialMesh = Instance.new("SpecialMesh")
    Dome.MeshType = Enum.MeshType.Sphere
    Dome.Parent = Ground

    for _, v: {any} in
        {
            {"House", 0.36, Vector3.new(0.25, 0.2, 0)},
            {"Pine1", 0.36, Vector3.new(-0.85, 0.2, 0.2)},
            {"Pine2", 0.28, Vector3.new(0.95, 0, 0.6)}
        }
    do
        local Piece: Model = Store:FindFirstChild(v[1]):Clone()
        Piece:ScaleTo(v[2])
        Piece:PivotTo(CFrame.new(v[3]))
        for _, Object: Instance in Piece:GetChildren() do
            Object.Parent = Globe
        end
    end

    local Glass: Part = Screens.Block(Globe, "Glass", "Paper", Vector3.new(3.1, 3.1, 3.1), CFrame.new(0, 0.42, 0))
    Glass.Shape = Enum.PartType.Ball
    Glass.Color = Color3.fromRGB(196, 224, 255)
    Glass.Transparency = 0.78
    Globe.WorldPivot = CFrame.identity
    Globe.Parent = Store
end

local function BuildModel(Store: Instance, Name: string, Parts: {Asset}): ()
    local Model: Model = Instance.new("Model")
    Model.Name = Name
    for _, v: Asset in Parts do
        local Object: MeshPart = AssetService:CreateMeshPartAsync(
            Content.fromUri(`rbxassetid://{v.Mesh}`),
            {CollisionFidelity = Enum.CollisionFidelity.Box}
        )
        Object.Name = v.Name
        Object.TextureID = `rbxassetid://{v.Texture}`
        Object.Anchored = true
        Object.CanCollide = false
        Object.CanTouch = false
        Object.CanQuery = false
        Object.Size = v.Size
        Object.CFrame = CFrame.Angles(0, Name == "Sled" and SledTurn or 0, 0) * CFrame.new(v.Offset)
        Object.Parent = Model
    end

    Model.WorldPivot = CFrame.identity
    Model.Parent = Store
end

return function(Screens: any): string
    local Old: Instance? = ReplicatedStorage:FindFirstChild("TelevisionProps")
    if Old then
        Old:Destroy()
    end

    local Store: Folder = Instance.new("Folder")
    Store.Name = "TelevisionProps"

    for Name: string, v: {Asset} in Assets do
        BuildModel(Store, Name, v)
    end

    BuildGlobe(Screens, Store)
    Store.Parent = ReplicatedStorage

    return `{#Store:GetChildren()} models for the news`
end