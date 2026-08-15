--[[
	TOUCH FLING v4.0 - ИСПРАВЛЕННЫЙ
	Delta Executor - Ragdoll Engine
]]

repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local playerGui = LocalPlayer:WaitForChild("PlayerGui")

-- НАСТРОЙКИ
local Settings = {
	TouchFlingEnabled = false,
	FlingPower = 500,
	FlingUpPower = 300,
	FlingRange = 15
}

print("TOUCH FLING v4.0 STARTING")

-- GUI
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "TouchFlingGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = playerGui

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 250, 0, 150)
Main.Position = UDim2.new(0.5, -125, 0, 50)
Main.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = ScreenGui

Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 10)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 35)
Title.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
Title.Text = "TOUCH FLING"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.BorderSizePixel = 0
Title.Parent = Main

Instance.new("UICorner", Title).CornerRadius = UDim.new(0, 10)

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(0, 210, 0, 45)
ToggleBtn.Position = UDim2.new(0, 20, 0, 45)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(255, 100, 100)
ToggleBtn.Text = "OFF"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 20
ToggleBtn.BorderSizePixel = 0
ToggleBtn.Parent = Main

Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0, 8)

-- Переменная для отслеживания
local LastFlingTime = 0
local CooldownPerPlayer = {}

ToggleBtn.MouseButton1Click:Connect(function()
	Settings.TouchFlingEnabled = not Settings.TouchFlingEnabled

	if Settings.TouchFlingEnabled then
		ToggleBtn.Text = "ON"
		ToggleBtn.BackgroundColor3 = Color3.fromRGB(100, 255, 100)
	else
		ToggleBtn.Text = "OFF"
		ToggleBtn.BackgroundColor3 = Color3.fromRGB(255, 100, 100)
		CooldownPerPlayer = {}
	end
end)

-- ФУНКЦИЯ ФЛИНГА (РЕАЛЬНЫЙ, НЕ ВИЗУАЛЬНЫЙ)
local function FlingCharacter(targetCharacter, myCharacter)
	if not targetCharacter or not myCharacter then return end

	local myRoot = myCharacter:FindFirstChild("HumanoidRootPart")
	local targetRoot = targetCharacter:FindFirstChild("HumanoidRootPart")

	if not myRoot or not targetRoot then return end

	local direction = (targetRoot.Position - myRoot.Position).Unit
	if direction.Magnitude == 0 then
		direction = Vector3.new(0, 1, 0)
	end

	local flingVelocity = Vector3.new(
		direction.X * Settings.FlingPower,
		Settings.FlingUpPower,
		direction.Z * Settings.FlingPower
	)

	-- Отключаем анимации цели
	local humanoid = targetCharacter:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		humanoid.Sit = false
	end

	-- Снимаем Anchored
	for _, part in ipairs(targetCharacter:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = false
		end
	end

	-- Применяем скорость ко всем частям
	for _, part in ipairs(targetCharacter:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Velocity = flingVelocity
			part.AssemblyLinearVelocity = flingVelocity
			part.RotVelocity = Vector3.new(
				math.random(-150, 150),
				math.random(-150, 150),
				math.random(-150, 150)
			)
			part.AssemblyAngularVelocity = Vector3.new(
				math.random(-100, 100),
				math.random(-100, 100),
				math.random(-100, 100)
			)
		end
	end

	-- Дополнительный телепорт для гарантии
	spawn(function()
		for i = 1, 30 do
			if not targetRoot or not targetRoot.Parent then break end
			local newPos = targetRoot.Position + direction * 20 + Vector3.new(0, 10, 0)
			targetRoot.CFrame = CFrame.new(newPos)
			targetRoot.Velocity = flingVelocity
			targetRoot.AssemblyLinearVelocity = flingVelocity
			task.wait(0.03)
		end
	end)
end

-- MAIN LOOP (проверка расстояния + касания)
RunService.RenderStepped:Connect(function()
	if not Settings.TouchFlingEnabled then return end
	if not LocalPlayer.Character then return end

	local myChar = LocalPlayer.Character
	local myHRP = myChar:FindFirstChild("HumanoidRootPart")
		or myChar:FindFirstChild("Torso")
		or myChar:FindFirstChild("Head")

	if not myHRP then return end

	local now = tick()

	-- Проверяем игроков
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local targetChar = player.Character
			if targetChar then
				local targetHRP = targetChar:FindFirstChild("HumanoidRootPart")
					or targetChar:FindFirstChild("Torso")
					or targetChar:FindFirstChild("Head")

				if targetHRP then
					local humanoid = targetChar:FindFirstChildOfClass("Humanoid")
					if humanoid and humanoid.Health > 0 then
						local distance = (myHRP.Position - targetHRP.Position).Magnitude

						if distance <= Settings.FlingRange then
							-- Кулдаун на игрока
							local lastTime = CooldownPerPlayer[player] or 0
							if now - lastTime > 1 then
								CooldownPerPlayer[player] = now
								FlingCharacter(targetChar, myChar)
							end
						end
					end
				end
			end
		end
	end

	-- Проверяем NPC
	for _, model in ipairs(workspace:GetDescendants()) do
		if model:IsA("Model") and model ~= myChar then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 then
				local targetHRP = model:FindFirstChild("HumanoidRootPart")
					or model:FindFirstChild("Torso")
					or model:FindFirstChild("Head")

				if targetHRP then
					local distance = (myHRP.Position - targetHRP.Position).Magnitude

					if distance <= Settings.FlingRange then
						local lastTime = CooldownPerPlayer[model] or 0
						if now - lastTime > 1 then
							CooldownPerPlayer[model] = now
							FlingCharacter(model, myChar)
						end
					end
				end
			end
		end
	end
end)

print("TOUCH FLING v4.0 READY")
