--[[ Anti Lag - Forsaken | 20 funções | Toggle + menu com imagem
     Só mexe nos gráficos do SEU cliente. Não altera o jogo para outros.
     Carregue com:
     loadstring(game:HttpGet("https://raw.githubusercontent.com/SEU_USUARIO/SEU_REPO/main/AntiLagForsaken.lua"))()
]]

local CONFIG = {
    USER = "pbedw123456-jpg",
    REPO = "Zjsjj",
    BRANCH = "main",
    ICON_TOGGLE = "1000361443.png", -- imagem do gatinho azul (botão flutuante)
    ICON_MENU = "1000362668.png",   -- imagem do desenho vermelho (topo do menu)
}

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UIS = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")
local LP = Players.LocalPlayer

--------------------------------------------------------------------
-- Imagens do GitHub
--------------------------------------------------------------------
local function loadImg(name)
    local url = ("https://raw.githubusercontent.com/%s/%s/%s/%s"):format(CONFIG.USER, CONFIG.REPO, CONFIG.BRANCH, name)
    local ok, res = pcall(function()
        local data = game:HttpGet(url)
        local file = "AntiLagForsaken_" .. name
        writefile(file, data)
        return getcustomasset(file)
    end)
    return ok and res or ""
end

--------------------------------------------------------------------
-- Guardar / restaurar valores originais
--------------------------------------------------------------------
local orig = setmetatable({}, { __mode = "k" })
local function setp(i, prop, v)
    orig[i] = orig[i] or {}
    if orig[i][prop] == nil then orig[i][prop] = i[prop] end
    i[prop] = v
end
local function restp(i, prop)
    if orig[i] and orig[i][prop] ~= nil then
        i[prop] = orig[i][prop]
        orig[i][prop] = nil
    end
end
local function apply(i, prop, v, on)
    if on then setp(i, prop, v) else restp(i, prop) end
end

local gorig = {}
local function gset(key, obj, prop, v, on)
    if on then
        if gorig[key] == nil then gorig[key] = obj[prop] end
        obj[prop] = v
    elseif gorig[key] ~= nil then
        obj[prop] = gorig[key]
        gorig[key] = nil
    end
end

local function isOther(i)
    local char = LP.Character
    return not (char and i:IsDescendantOf(char))
end

--------------------------------------------------------------------
-- As 20 funções
-- g = global (liga/desliga), i = por instância (aplicado em tudo + novos objetos)
--------------------------------------------------------------------
local F = {
    { n = "1. Qualidade gráfica mínima", g = function(on)
        settings().Rendering.QualityLevel = on and Enum.QualityLevel.Level01 or Enum.QualityLevel.Automatic
    end },
    { n = "2. Desativar sombras globais", g = function(on)
        gset("shadows", Lighting, "GlobalShadows", false, on)
    end },
    { n = "3. Remover efeitos de pós-processamento", i = function(v, on)
        if v:IsA("PostEffect") then apply(v, "Enabled", false, on) end
    end },
    { n = "4. Remover atmosfera", i = function(v, on)
        if v:IsA("Atmosphere") then apply(v, "Density", 0, on); apply(v, "Haze", 0, on) end
    end },
    { n = "5. Remover neblina", g = function(on)
        gset("fogend", Lighting, "FogEnd", 9e9, on)
    end },
    { n = "6. Materiais lisos (Plastic)", i = function(v, on)
        if v:IsA("BasePart") and not v:IsA("MeshPart") or v:IsA("MeshPart") then
            if v:IsA("BasePart") and isOther(v) then apply(v, "Material", Enum.Material.SmoothPlastic, on) end
        end
    end },
    { n = "7. Esconder texturas e decals", i = function(v, on)
        if v:IsA("Decal") or v:IsA("Texture") then apply(v, "Transparency", 1, on) end
    end },
    { n = "8. Desativar Beams e Trails", i = function(v, on)
        if v:IsA("Beam") or v:IsA("Trail") then apply(v, "Enabled", false, on) end
    end },
    { n = "9. Desativar partículas, fogo e fumaça", i = function(v, on)
        if v:IsA("ParticleEmitter") or v:IsA("Fire") or v:IsA("Smoke") or v:IsA("Sparkles") then
            apply(v, "Enabled", false, on)
        end
    end },
    { n = "10. Desativar luzes dinâmicas", i = function(v, on)
        if v:IsA("PointLight") or v:IsA("SpotLight") or v:IsA("SurfaceLight") then
            apply(v, "Enabled", false, on)
        end
    end },
    { n = "11. Sem CastShadow nas peças", i = function(v, on)
        if v:IsA("BasePart") then apply(v, "CastShadow", false, on) end
    end },
    { n = "12. Zerar reflexos", i = function(v, on)
        if v:IsA("BasePart") then apply(v, "Reflectance", 0, on) end
    end },
    { n = "13. Malhas em modo performance", i = function(v, on)
        if v:IsA("MeshPart") then apply(v, "RenderFidelity", Enum.RenderFidelity.Performance, on) end
    end },
    { n = "14. Água simplificada", g = function(on)
        local t = workspace:FindFirstChildOfClass("Terrain")
        if not t then return end
        gset("w1", t, "WaterWaveSize", 0, on)
        gset("w2", t, "WaterWaveSpeed", 0, on)
        gset("w3", t, "WaterReflectance", 0, on)
        gset("w4", t, "WaterTransparency", 1, on)
    end },
    { n = "15. Iluminação modo Compatibilidade", g = function(on)
        pcall(function()
            if on then
                gorig.tech = gorig.tech or gethiddenproperty(Lighting, "Technology")
                sethiddenproperty(Lighting, "Technology", Enum.Technology.Compatibility)
            elseif gorig.tech then
                sethiddenproperty(Lighting, "Technology", gorig.tech)
                gorig.tech = nil
            end
        end)
    end },
    { n = "16. Esconder acessórios dos outros", i = function(v, on)
        if v:IsA("Accessory") and isOther(v) then
            local h = v:FindFirstChild("Handle")
            if h then apply(h, "Transparency", 1, on) end
        end
    end },
    { n = "17. Desativar reverb de áudio", g = function(on)
        gset("reverb", SoundService, "AmbientReverb", Enum.ReverbType.NoReverb, on)
    end },
    { n = "18. Desativar balões de chat", g = function(on)
        pcall(function()
            local b = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
            if b then gset("bubble", b, "Enabled", false, on) end
        end)
    end },
    { n = "19. Desbloquear FPS", g = function(on)
        if setfpscap then setfpscap(on and 999 or 60) end
    end },
    { n = "20. Limpeza de memória automática", g = function(on)
        F.gcOn = on
    end },
}

task.spawn(function()
    while task.wait(30) do
        if F.gcOn then collectgarbage("collect") end
    end
end)

--------------------------------------------------------------------
-- Motor
--------------------------------------------------------------------
local state = {}
local roots = { workspace, Lighting }

local function runInst(f, on)
    for _, r in ipairs(roots) do
        for _, v in ipairs(r:GetDescendants()) do pcall(f, v, on) end
    end
end

local function setFeature(idx, on)
    state[idx] = on
    local f = F[idx]
    if f.g then pcall(f.g, on) end
    if f.i then task.spawn(runInst, f.i, on) end
end

for _, r in ipairs(roots) do
    r.DescendantAdded:Connect(function(v)
        for idx, f in ipairs(F) do
            if state[idx] and f.i then pcall(f.i, v, true) end
        end
    end)
end

--------------------------------------------------------------------
-- Interface
--------------------------------------------------------------------
local parent = (gethui and gethui()) or game:GetService("CoreGui")
local gui = Instance.new("ScreenGui")
gui.Name = "AntiLagForsaken"
gui.ResetOnSpawn = false
gui.Parent = parent

local function corner(o, r) local c = Instance.new("UICorner", o); c.CornerRadius = UDim.new(0, r) end

-- Botão flutuante (toggle) com a imagem do gatinho
local toggle = Instance.new("ImageButton")
toggle.Size = UDim2.fromOffset(56, 56)
toggle.Position = UDim2.new(0, 14, 0.5, -28)
toggle.BackgroundColor3 = Color3.fromRGB(15, 20, 40)
toggle.Image = loadImg(CONFIG.ICON_TOGGLE)
toggle.ScaleType = Enum.ScaleType.Fit
toggle.Parent = gui
corner(toggle, 28)
local ts = Instance.new("UIStroke", toggle); ts.Color = Color3.fromRGB(70, 140, 255); ts.Thickness = 2

-- Menu
local menu = Instance.new("Frame")
menu.Size = UDim2.fromOffset(290, 400)
menu.Position = UDim2.new(0.5, -145, 0.5, -200)
menu.BackgroundColor3 = Color3.fromRGB(18, 20, 32)
menu.Visible = false
menu.Parent = gui
corner(menu, 12)
local ms = Instance.new("UIStroke", menu); ms.Color = Color3.fromRGB(70, 140, 255); ms.Thickness = 2

local header = Instance.new("ImageLabel")
header.Size = UDim2.new(1, 0, 0, 80)
header.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
header.Image = loadImg(CONFIG.ICON_MENU)
header.ScaleType = Enum.ScaleType.Fit
header.Parent = menu
corner(header, 12)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 26)
title.Position = UDim2.fromOffset(0, 82)
title.BackgroundTransparency = 1
title.Text = "Anti Lag - Forsaken"
title.TextColor3 = Color3.fromRGB(120, 180, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.Parent = menu

local allBtn = Instance.new("TextButton")
allBtn.Size = UDim2.new(1, -20, 0, 28)
allBtn.Position = UDim2.fromOffset(10, 110)
allBtn.BackgroundColor3 = Color3.fromRGB(50, 100, 220)
allBtn.Text = "Ativar tudo"
allBtn.TextColor3 = Color3.new(1, 1, 1)
allBtn.Font = Enum.Font.GothamBold
allBtn.TextSize = 14
allBtn.Parent = menu
corner(allBtn, 8)

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -20, 1, -150)
list.Position = UDim2.fromOffset(10, 144)
list.BackgroundTransparency = 1
list.ScrollBarThickness = 4
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = menu
local layout = Instance.new("UIListLayout", list); layout.Padding = UDim.new(0, 5)

local ON, OFF = Color3.fromRGB(40, 160, 90), Color3.fromRGB(45, 48, 70)
local buttons = {}
for idx, f in ipairs(F) do
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -6, 0, 30)
    b.BackgroundColor3 = OFF
    b.Text = f.n
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.Gotham
    b.TextSize = 12
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.Parent = list
    corner(b, 6)
    Instance.new("UIPadding", b).PaddingLeft = UDim.new(0, 8)
    buttons[idx] = b
    b.MouseButton1Click:Connect(function()
        local on = not state[idx]
        setFeature(idx, on)
        b.BackgroundColor3 = on and ON or OFF
    end)
end

local allOn = false
allBtn.MouseButton1Click:Connect(function()
    allOn = not allOn
    for idx = 1, #F do
        setFeature(idx, allOn)
        buttons[idx].BackgroundColor3 = allOn and ON or OFF
    end
    allBtn.Text = allOn and "Desativar tudo" or "Ativar tudo"
end)

-- Arrastar o botão + abrir/fechar menu
local dragging, dragStart, startPos, moved
toggle.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging, moved = true, false
        dragStart, startPos = input.Position, toggle.Position
    end
end)
UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        if d.Magnitude > 6 then moved = true end
        toggle.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)
UIS.InputEnded:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        dragging = false
        if not moved then menu.Visible = not menu.Visible end
    end
end)
