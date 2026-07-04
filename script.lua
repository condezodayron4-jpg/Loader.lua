-- SERVICIOS
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

-- CONFIGURACIÓN AJUSTADA PARA 360°, HITBOXES Y GIROS RÁPIDOS
local Config = {
    ScriptActivo = true,
    AutopuntadoLibre = true,    -- ACTIVADO por defecto para que persiga solo
    ApuntadoPorTecla = false,
    FOV = 120,                  -- Al agrandarlo en el panel, el radio 3D crece
    SuavidadNormal = 0.25,      -- Suavidad cuando ya lo estás viendo
    SuavidadGiroRapido = 0.60,  -- Giro ultra rápido si el enemigo está atrás o volteado
    ComprobarParedes = true,    
    TeclaApuntado = Enum.KeyCode.E,
    ParteCuerpo = "Head"        -- "Head" (Cabeza) o "HumanoidRootPart" (Pecho)
}

local LocalPlayer = Players.LocalPlayer
local Camara = Workspace.CurrentCamera
local ApuntandoTeclado = false
local ObjetivoActual = nil

---
--- 1. CREACIÓN DE LA INTERFAZ VISUAL (UI)
---
local ScreenGui = Instance.new("ScreenGui", LocalPlayer:WaitForChild("PlayerGui"))
ScreenGui.Name = "VIP_Menu_360"
ScreenGui.ResetOnSpawn = false

-- PANEL PRINCIPAL (Agrandado a 410 de alto para los nuevos botones)
local FramePrincipal = Instance.new("Frame", ScreenGui)
FramePrincipal.Size = UDim2.new(0, 240, 0, 410)
FramePrincipal.Position = UDim2.new(0.5, -120, 0.5, -205)
FramePrincipal.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
FramePrincipal.BorderSizePixel = 0
Instance.new("UICorner", FramePrincipal).CornerRadius = UDim.new(0, 8)

-- Título (Barra de arrastre)
local Titulo = Instance.new("TextLabel", FramePrincipal)
Titulo.Size = UDim2.new(1, 0, 0, 40)
Titulo.Text = "  PANEL VIP 360° AUTO"
Titulo.TextColor3 = Color3.fromRGB(255, 215, 0)
Titulo.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
Titulo.TextXAlignment = Enum.TextXAlignment.Left
Titulo.Font = Enum.Font.SourceSansBold
Titulo.TextSize = 16
Instance.new("UICorner", Titulo).CornerRadius = UDim.new(0, 8)

-- Botón Cerrar "X"
local CerrarBtn = Instance.new("TextButton", FramePrincipal)
CerrarBtn.Size = UDim2.new(0, 35, 0, 35)
CerrarBtn.Position = UDim2.new(1, -40, 0, 2)
CerrarBtn.Text = "X"
CerrarBtn.TextColor3 = Color3.fromRGB(255, 85, 85)
CerrarBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
CerrarBtn.Font = Enum.Font.SourceSansBold
CerrarBtn.TextSize = 18
Instance.new("UICorner", CerrarBtn).CornerRadius = UDim.new(0, 6)

-- CUADRADO VIP (Al cerrar)
local CuadradoVIP = Instance.new("TextButton", ScreenGui)
CuadradoVIP.Size = UDim2.new(0, 60, 0, 60)
CuadradoVIP.Position = UDim2.new(0.1, 0, 0.1, 0)
CuadradoVIP.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
CuadradoVIP.BorderSizePixel = 3
CuadradoVIP.BorderColor3 = Color3.fromRGB(255, 0, 0)
CuadradoVIP.Text = "VIP"
CuadradoVIP.TextColor3 = Color3.fromRGB(255, 215, 0)
CuadradoVIP.Font = Enum.Font.SourceSansBold
CuadradoVIP.TextSize = 20
CuadradoVIP.Visible = false
Instance.new("UICorner", CuadradoVIP).CornerRadius = UDim.new(0, 6)

-- CÍRCULO VISUAL DE FOV
local FOVCirculo = Instance.new("Frame", ScreenGui)
FOVCirculo.AnchorPoint = Vector2.new(0.5, 0.5)
FOVCirculo.Position = UDim2.new(0.5, 0, 0.5, 0)
FOVCirculo.Size = UDim2.new(0, Config.FOV * 2, 0, Config.FOV * 2)
FOVCirculo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
FOVCirculo.BackgroundTransparency = 0.96
local UICornerFOV = Instance.new("UICorner", FOVCirculo)
UICornerFOV.CornerRadius = UDim.new(0.5, 0)

---
--- 2. SISTEMA DE APERTURA, CIERRE Y ARRASTRE
---
CerrarBtn.MouseButton1Click:Connect(function()
    FramePrincipal.Visible = false
    CuadradoVIP.Visible = true
end)

CuadradoVIP.MouseButton1Click:Connect(function()
    FramePrincipal.Visible = true
    CuadradoVIP.Visible = false
end)

local function ConfigurarArrastre(instanciaFrame)
    local arrastrando, inicioArrastre, posicionInicial
    instanciaFrame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            arrastrando = true
            inicioArrastre = input.Position
            posicionInicial = instanciaFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then arrastrando = false end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if arrastrando and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - inicioArrastre
            instanciaFrame.Position = UDim2.new(
                posicionInicial.X.Scale, posicionInicial.X.Offset + delta.X,
                posicionInicial.Y.Scale, posicionInicial.Y.Offset + delta.Y
            )
        end
    end)
end
ConfigurarArrastre(FramePrincipal)
ConfigurarArrastre(CuadradoVIP)

---
--- 3. CREACIÓN DE TOGGLES
---
local function CrearToggle(texto, yPos, key)
    local Boton = Instance.new("TextButton", FramePrincipal)
    Boton.Size = UDim2.new(1, -20, 0, 35)
    Boton.Position = UDim2.new(0, 10, 0, yPos)
    Boton.Font = Enum.Font.SourceSans
    Boton.TextSize = 14
    Boton.BorderSizePixel = 0
    Instance.new("UICorner", Boton).CornerRadius = UDim.new(0, 5)
    
    local function Renderizar()
        if Config[key] then
            Boton.Text = texto .. ": [ ACTIVO ]"
            Boton.BackgroundColor3 = Color3.fromRGB(46, 117, 89)
            Boton.TextColor3 = Color3.fromRGB(255, 255, 255)
        else
            Boton.Text = texto .. ": [ INACTIVO ]"
            Boton.BackgroundColor3 = Color3.fromRGB(55, 55, 55)
            Boton.TextColor3 = Color3.fromRGB(160, 160, 160)
        end
    end
    Boton.MouseButton1Click:Connect(function() Config[key] = not Config[key]; Renderizar() end)
    Renderizar()
end

CrearToggle("Script General", 55, "ScriptActivo")
CrearToggle("Autopuntado Automático", 100, "AutopuntadoLibre")
CrearToggle("Comprobar Paredes", 145, "ComprobarParedes")

---
--- SECCIÓN NUEVA: INTERFAZ DE HITBOX (CABEZA / PECHO)
---
local BotonCabeza = Instance.new("TextButton", FramePrincipal)
local BotonPecho = Instance.new("TextButton", FramePrincipal)

local function ActualizarEstiloCuerpo()
    if Config.ParteCuerpo == "Head" then
        BotonCabeza.Text = "Apuntar a: [ CABEZA ]"
        BotonCabeza.BackgroundColor3 = Color3.fromRGB(150, 0, 0)
        BotonCabeza.TextColor3 = Color3.fromRGB(255, 215, 0)
        
        BotonPecho.Text = "Apuntar al Pecho"
        BotonPecho.BackgroundColor3 = Color3.fromRGB(55, 55, 55)
        BotonPecho.TextColor3 = Color3.fromRGB(160, 160, 160)
    else
        BotonPecho.Text = "Apuntar a: [ PECHO ]"
        BotonPecho.BackgroundColor3 = Color3.fromRGB(30, 80, 130)
        BotonPecho.TextColor3 = Color3.fromRGB(255, 255, 255)
        
        BotonCabeza.Text = "Apuntar a la Cabeza"
        BotonCabeza.BackgroundColor3 = Color3.fromRGB(55, 55, 55)
        BotonCabeza.TextColor3 = Color3.fromRGB(160, 160, 160)
    end
end

BotonCabeza.Size = UDim2.new(1, -20, 0, 35)
BotonCabeza.Position = UDim2.new(0, 10, 0, 190)
BotonCabeza.Font = Enum.Font.SourceSansBold
BotonCabeza.TextSize = 14
BotonCabeza.BorderSizePixel = 0
Instance.new("UICorner", BotonCabeza).CornerRadius = UDim.new(0, 5)
BotonCabeza.MouseButton1Click:Connect(function()
    Config.ParteCuerpo = "Head"
    ActualizarEstiloCuerpo()
end)

BotonPecho.Size = UDim2.new(1, -20, 0, 35)
BotonPecho.Position = UDim2.new(0, 10, 0, 235)
BotonPecho.Font = Enum.Font.SourceSansBold
BotonPecho.TextSize = 14
BotonPecho.BorderSizePixel = 0
Instance.new("UICorner", BotonPecho).CornerRadius = UDim.new(0, 5)
BotonPecho.MouseButton1Click:Connect(function()
    Config.ParteCuerpo = "HumanoidRootPart"
    ActualizarEstiloCuerpo()
end)

ActualizarEstiloCuerpo()

-- Ajuste de FOV Dinámico
local LabelFOV = Instance.new("TextLabel", FramePrincipal)
LabelFOV.Size = UDim2.new(1, -20, 0, 25)
LabelFOV.Position = UDim2.new(0, 10, 0, 285)
LabelFOV.Text = "Tamaño FOV (Rango 3D): " .. Config.FOV
LabelFOV.TextColor3 = Color3.fromRGB(200, 200, 200)
LabelFOV.BackgroundTransparency = 1
LabelFOV.TextSize = 14

local MenosFOV = Instance.new("TextButton", FramePrincipal)
MenosFOV.Size = UDim2.new(0, 45, 0, 30)
MenosFOV.Position = UDim2.new(0, 40, 0, 315)
MenosFOV.Text = "-"
MenosFOV.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
MenosFOV.TextColor3 = Color3.fromRGB(255, 255, 255)
Instance.new("UICorner", MenosFOV).CornerRadius = UDim.new(0, 4)

local MasFOV = Instance.new("TextButton", FramePrincipal)
MasFOV.Size = UDim2.new(0, 45, 0, 30)
MasFOV.Position = UDim2.new(1, -85, 0, 315)
MasFOV.Text = "+"
MasFOV.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
MasFOV.TextColor3 = Color3.fromRGB(255, 255, 255)
Instance.new("UICorner", MasFOV).CornerRadius = UDim.new(0, 4)

local function ActualizarFOV(valor)
    Config.FOV = math.clamp(Config.FOV + valor, 20, 500)
    LabelFOV.Text = "Tamaño FOV (Rango 3D): " .. Config.FOV
    FOVCirculo.Size = UDim2.new(0, Config.FOV * 2, 0, Config.FOV * 2)
end
MasFOV.MouseButton1Click:Connect(function() ActualizarFOV(25) end)
MenosFOV.MouseButton1Click:Connect(function() ActualizarFOV(-25) end)

---
--- 4. LÓGICA DE DETECCIÓN EN 360° (ATRÁS Y ADELANTE)
---
local function VerificarVisibilidad(targetPart)
    if not Config.ComprobarParedes then return true end
    local Parametros = RaycastParams.new()
    Parametros.FilterType = Enum.RaycastFilterType.Exclude
    Parametros.FilterDescendantsInstances = {LocalPlayer.Character, targetPart.Parent}
    local Resultado = Workspace:Raycast(Camara.CFrame.Position, targetPart.Position - Camara.CFrame.Position, Parametros)
    return Resultado == nil
end

local function BuscarEnemigo360()
    local PersonajeLocal = LocalPlayer.Character
    if not PersonajeLocal or not PersonajeLocal:FindFirstChild("HumanoidRootPart") then return nil end
    
    local ObjetivoSeleccionado = nil
    local RangoMaximo3D = Config.FOV / 2 
    local MenorDistancia = RangoMaximo3D

    for _, Jugador in ipairs(Players:GetPlayers()) do
        if Jugador ~= LocalPlayer and Jugador.Character then
            -- Cambia dinámicamente según la opción elegida (Head o HumanoidRootPart)
            local root = Jugador.Character:FindFirstChild(Config.ParteCuerpo)
            local hum = Jugador.Character:FindFirstChildOfClass("Humanoid")
            
            if root and hum and hum.Health > 0 then
                local Distancia3D = (root.Position - PersonajeLocal.HumanoidRootPart.Position).Magnitude
                
                if Distancia3D < MenorDistancia then
                    if VerificarVisibilidad(root) then
                        MenorDistancia = Distancia3D
                        ObjetivoSeleccionado = root
                    end
                end
            end
        end
    end
    return ObjetivoSeleccionado
end

-- Controles de teclas
UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Config.TeclaApuntado then ApuntandoTeclado = true end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Config.TeclaApuntado then ApuntandoTeclado = false end
end)

-- BUCLE DE RENDERIZADO MODIFICADO PARA COMPORTAMIENTO POR HITBOX
RunService.RenderStepped:Connect(function()
    if not Config.ScriptActivo then return end
    
    local PermitirApuntado = Config.AutopuntadoLibre or (Config.ApuntadoPorTecla and ApuntandoTeclado)
    
    if PermitirApuntado then
        ObjetivoActual = BuscarEnemigo360()
        
        if ObjetivoActual then
            local PosicionCamara = Camara.CFrame.Position
            local CFrameObjetivo = CFrame.lookAt(PosicionCamara, ObjetivoActual.Position)
            
            local DireccionCamara = Camara.CFrame.LookVector
            local DireccionHaciaEnemigo = (ObjetivoActual.Position - PosicionCamara).Unit
            local ProductoPunto = DireccionCamara:Dot(DireccionHaciaEnemigo)
            
            local SuavidadActual = Config.SuavidadNormal
            
            -- CONDICIONALES DE HITBOX PEDIDAS:
            if Config.ParteCuerpo == "HumanoidRootPart" then
                -- Si es Pecho: Clava la mira rígidamente (0.85 es casi instantáneo) sin moverse nada
                SuavidadActual = 0.85
            else
                -- Si es Cabeza: Rastreo dinámico. Si está en la espalda (atrás), mete el latigazo veloz.
                if ProductoPunto < 0.3 then
                    SuavidadActual = Config.SuavidadGiroRapido
                end
            end
            
            -- Aplica el CFrame modificado a tiempo real
            Camara.CFrame = Camara.CFrame:Lerp(CFrameObjetivo, SuavidadActual)
        end
    else
        ObjetivoActual = nil
    end
end)
