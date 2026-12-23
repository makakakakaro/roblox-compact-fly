local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Настройки
local DEFAULT_SPEED = 60
local MIN_SPEED = 10
local MAX_SPEED = 200
local SPEED_STEP = 10
local SMOOTHNESS = 10

-- Состояние
local flying = false
local collapsed = false
local flySpeed = DEFAULT_SPEED
local currentVelocity = Vector3.zero
local goingUp = false
local goingDown = false

local renderConn = nil
local jumpBeganConn = nil
local flyAttachment = nil
local linearVelocity = nil
local alignOrientation = nil
local boundJumpBtn = nil

-- Цвета
local COLOR_BG = Color3.fromRGB(20, 22, 30)
local COLOR_BORDER = Color3.fromRGB(65, 72, 95)
local COLOR_TEXT = Color3.fromRGB(238, 241, 248)
local COLOR_MUTED = Color3.fromRGB(150, 160, 185)
local COLOR_OFF = Color3.fromRGB(52, 57, 74)
local COLOR_ON = Color3.fromRGB(56, 196, 134)
local COLOR_BTN = Color3.fromRGB(36, 40, 56)

-- Удаление старой копии меню
local existing = playerGui:FindFirstChild("CompactFlyGui")
if existing then
	existing:Destroy()
end
local existingControls = playerGui:FindFirstChild("CompactFlyControlsGui")
if existingControls then
	existingControls:Destroy()
end

-- Основное компактное меню
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CompactFlyGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Отдельный ScreenGui для кнопки снижения (чтобы совпадать по координатам с TouchGui)
local controlsGui = Instance.new("ScreenGui")
controlsGui.Name = "CompactFlyControlsGui"
controlsGui.ResetOnSpawn = false
controlsGui.IgnoreGuiInset = true
controlsGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
controlsGui.Parent = playerGui

local FULL_SIZE = UDim2.fromOffset(190, 92)
local MINI_SIZE = UDim2.fromOffset(132, 32)
local MIN_WIDTH = 164
local MIN_HEIGHT = 86
local MAX_WIDTH = 340
local MAX_HEIGHT = 220
local currentFullSize = FULL_SIZE

local mainFrame = Instance.new("Frame")
mainFrame.Name = "Main"
mainFrame.Size = FULL_SIZE
mainFrame.Position = UDim2.new(0.5, -95, 0.12, 0)
mainFrame.BackgroundColor3 = COLOR_BG
mainFrame.BackgroundTransparency = 0.08
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Active = true
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = COLOR_BORDER
mainStroke.Thickness = 1
mainStroke.Transparency = 0.3
mainStroke.Parent = mainFrame

-- Верхняя панель (перетаскивание пальцем)
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 32)
titleBar.BackgroundTransparency = 1
titleBar.Active = true
titleBar.Parent = mainFrame

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -40, 1, 0)
titleLabel.Position = UDim2.fromOffset(12, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.GothamSemibold
titleLabel.Text = "Полёт"
titleLabel.TextColor3 = COLOR_TEXT
titleLabel.TextSize = 12
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

local collapseBtn = Instance.new("TextButton")
collapseBtn.Size = UDim2.fromOffset(26, 22)
collapseBtn.Position = UDim2.new(1, -32, 0, 5)
collapseBtn.BackgroundColor3 = COLOR_BTN
collapseBtn.Font = Enum.Font.GothamBold
collapseBtn.Text = "–"
collapseBtn.TextColor3 = COLOR_TEXT
collapseBtn.TextSize = 13
collapseBtn.AutoButtonColor = false
collapseBtn.Parent = titleBar

local collapseCorner = Instance.new("UICorner")
collapseCorner.CornerRadius = UDim.new(0, 6)
collapseCorner.Parent = collapseBtn

-- Контейнер содержимого (скрывается при сворачивании)
local content = Instance.new("Frame")
content.Size = UDim2.new(1, 0, 1, -32)
content.Position = UDim2.fromOffset(0, 32)
content.BackgroundTransparency = 1
content.Parent = mainFrame

local divider = Instance.new("Frame")
divider.Size = UDim2.new(1, -24, 0, 1)
divider.Position = UDim2.fromOffset(12, 0)
divider.BackgroundColor3 = COLOR_BORDER
divider.BackgroundTransparency = 0.5
divider.BorderSizePixel = 0
divider.Parent = content

-- Переключатель
local statusLabel = Instance.new("TextLabel")
statusLabel.AnchorPoint = Vector2.new(0, 0.5)
statusLabel.Size = UDim2.new(1, -72, 0, 24)
statusLabel.Position = UDim2.new(0, 12, 0.28, 0)
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.GothamMedium
statusLabel.Text = "Выключен"
statusLabel.TextColor3 = COLOR_MUTED
statusLabel.TextSize = 12
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = content

local switchBtn = Instance.new("TextButton")
switchBtn.AnchorPoint = Vector2.new(1, 0.5)
switchBtn.Size = UDim2.fromOffset(44, 24)
switchBtn.Position = UDim2.new(1, -12, 0.28, 0)
switchBtn.BackgroundColor3 = COLOR_OFF
switchBtn.Text = ""
switchBtn.AutoButtonColor = false
switchBtn.Parent = content

local switchCorner = Instance.new("UICorner")
switchCorner.CornerRadius = UDim.new(1, 0)
switchCorner.Parent = switchBtn

local switchKnob = Instance.new("Frame")
switchKnob.Size = UDim2.fromOffset(18, 18)
switchKnob.Position = UDim2.fromOffset(3, 3)
switchKnob.BackgroundColor3 = Color3.new(1, 1, 1)
switchKnob.BorderSizePixel = 0
switchKnob.Parent = switchBtn

local knobCorner = Instance.new("UICorner")
knobCorner.CornerRadius = UDim.new(1, 0)
knobCorner.Parent = switchKnob

-- Скорость
local speedLabel = Instance.new("TextLabel")
speedLabel.AnchorPoint = Vector2.new(0, 0.5)
speedLabel.Size = UDim2.new(1, -86, 0, 22)
speedLabel.Position = UDim2.new(0, 12, 0.72, 0)
speedLabel.BackgroundTransparency = 1
speedLabel.Font = Enum.Font.Gotham
speedLabel.Text = "Скорость: " .. tostring(flySpeed)
speedLabel.TextColor3 = COLOR_MUTED
speedLabel.TextSize = 11
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.Parent = content

local function makeButton(parent, text, size, pos)
	local btn = Instance.new("TextButton")
	btn.Size = size
	btn.Position = pos
	btn.BackgroundColor3 = COLOR_BTN
	btn.Font = Enum.Font.GothamBold
	btn.Text = text
	btn.TextColor3 = COLOR_TEXT
	btn.TextSize = 12
	btn.AutoButtonColor = false
	btn.Parent = parent

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 7)
	c.Parent = btn
	return btn
end

local minusBtn = makeButton(content, "-", UDim2.fromOffset(26, 22), UDim2.new(1, -42, 0.72, 0))
minusBtn.AnchorPoint = Vector2.new(1, 0.5)
local plusBtn = makeButton(content, "+", UDim2.fromOffset(26, 22), UDim2.new(1, -12, 0.72, 0))
plusBtn.AnchorPoint = Vector2.new(1, 0.5)

-- Треугольник изменения размера в правом нижнем углу меню
local resizeHandle = Instance.new("TextButton")
resizeHandle.Name = "ResizeHandle"
resizeHandle.AnchorPoint = Vector2.new(1, 1)
resizeHandle.Size = UDim2.fromOffset(20, 20)
resizeHandle.Position = UDim2.new(1, -1, 1, -1)
resizeHandle.BackgroundTransparency = 1
resizeHandle.Text = ""
resizeHandle.AutoButtonColor = false
resizeHandle.Active = true
resizeHandle.ZIndex = 5
resizeHandle.Parent = mainFrame

local resizeLines = {}
local lineSpecs = {
	{ len = 11, x = 11, y = 11 },
	{ len = 7, x = 13, y = 13 },
	{ len = 3, x = 15, y = 15 },
}
for i, spec in ipairs(lineSpecs) do
	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Size = UDim2.fromOffset(spec.len, 1.5)
	line.Position = UDim2.fromOffset(spec.x, spec.y)
	line.Rotation = -45
	line.BackgroundColor3 = COLOR_MUTED
	line.BackgroundTransparency = 0.25
	line.BorderSizePixel = 0
	line.ZIndex = 6
	line.Parent = resizeHandle

	local lc = Instance.new("UICorner")
	lc.CornerRadius = UDim.new(1, 0)
	lc.Parent = line
	resizeLines[i] = line
end

-- Кнопка приседа / спуска (по размеру и поведению точь-в-точь как кнопка прыжка)
local downBtn = Instance.new("TextButton")
downBtn.Name = "CrouchDownButton"
downBtn.Size = UDim2.fromOffset(70, 70)
downBtn.Position = UDim2.new(1, -90, 1, -80)
downBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
downBtn.BackgroundTransparency = 0.55
downBtn.Font = Enum.Font.GothamBold
downBtn.Text = "▼"
downBtn.TextColor3 = Color3.new(1, 1, 1)
downBtn.TextTransparency = 0.15
downBtn.TextSize = 28
downBtn.AutoButtonColor = false
downBtn.Active = true
downBtn.Selectable = false
downBtn.Visible = false
downBtn.Parent = controlsGui

local downCorner = Instance.new("UICorner")
downCorner.CornerRadius = UDim.new(1, 0)
downCorner.Parent = downBtn

local downStroke = Instance.new("UIStroke")
downStroke.Color = Color3.new(1, 1, 1)
downStroke.Thickness = 2
downStroke.Transparency = 0.65
downStroke.Parent = downBtn

local function setDownVisual(pressed)
	if pressed then
		downBtn.BackgroundColor3 = COLOR_ON
		downBtn.BackgroundTransparency = 0.25
		downStroke.Color = COLOR_ON
		downStroke.Transparency = 0.2
	else
		downBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		downBtn.BackgroundTransparency = 0.55
		downStroke.Color = Color3.new(1, 1, 1)
		downStroke.Transparency = 0.65
	end
end

-- Поиск нативной кнопки прыжка Roblox
local function getJumpButton()
	local touchGui = playerGui:FindFirstChild("TouchGui")
	if not touchGui then return nil, nil end
	local controlFrame = touchGui:FindFirstChild("TouchControlFrame")
	if not controlFrame then return nil, touchGui end
	return controlFrame:FindFirstChild("JumpButton"), touchGui
end

-- Адаптация размера и позиции кнопки спуска и плавный сдвиг кнопки прыжка вверх
local movedJumpBtn = nil
local originalJumpPos = nil
local originalJumpAbsPos = nil
local jumpMoveTween = nil
local isAnimatingJump = false

local function getJumpShiftAmount(jumpBtn)
	local h = math.max(40, jumpBtn.AbsoluteSize.Y)
	local gap = math.clamp(math.floor(h * 0.12), 6, 14)
	return h + gap
end

local function shiftJumpButton(up)
	if up then
		local jumpBtn = getJumpButton()
		if not jumpBtn then return end

		if movedJumpBtn ~= jumpBtn or not movedJumpBtn.Parent then
			movedJumpBtn = jumpBtn
			originalJumpPos = jumpBtn.Position
			originalJumpAbsPos = jumpBtn.AbsolutePosition
		end

		if jumpMoveTween then
			jumpMoveTween:Cancel()
			jumpMoveTween = nil
		end

		local shift = getJumpShiftAmount(jumpBtn)
		local targetPos = UDim2.new(
			originalJumpPos.X.Scale,
			originalJumpPos.X.Offset,
			originalJumpPos.Y.Scale,
			originalJumpPos.Y.Offset - shift
		)

		isAnimatingJump = true
		jumpMoveTween = TweenService:Create(
			jumpBtn,
			TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ Position = targetPos }
		)
		jumpMoveTween.Completed:Connect(function()
			isAnimatingJump = false
			jumpMoveTween = nil
		end)
		jumpMoveTween:Play()
	else
		if movedJumpBtn and movedJumpBtn.Parent and originalJumpPos then
			if jumpMoveTween then
				jumpMoveTween:Cancel()
				jumpMoveTween = nil
			end

			isAnimatingJump = true
			jumpMoveTween = TweenService:Create(
				movedJumpBtn,
				TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
				{ Position = originalJumpPos }
			)
			jumpMoveTween.Completed:Connect(function()
				isAnimatingJump = false
				jumpMoveTween = nil
			end)
			jumpMoveTween:Play()
		end
	end
end

local function positionDownButton()
	local jumpBtn, touchGui = getJumpButton()
	if not jumpBtn then
		local fallbackSize = 70
		downBtn.Size = UDim2.fromOffset(fallbackSize, fallbackSize)
		downBtn.TextSize = 28
		downBtn.Position = UDim2.new(1, -90, 1, -80)
		return
	end

	controlsGui.IgnoreGuiInset = touchGui.IgnoreGuiInset

	if movedJumpBtn ~= jumpBtn or not originalJumpAbsPos then
		movedJumpBtn = jumpBtn
		originalJumpPos = jumpBtn.Position
		originalJumpAbsPos = jumpBtn.AbsolutePosition
	end

	local absSize = jumpBtn.AbsoluteSize
	local w = math.max(40, absSize.X)
	local h = math.max(40, absSize.Y)

	-- Всегда делаем точно такого же размера, как кнопка прыжка
	downBtn.Size = UDim2.fromOffset(w, h)
	downBtn.TextSize = math.clamp(math.floor(math.min(w, h) * 0.4), 16, 48)
	downStroke.Thickness = math.clamp(math.floor(math.min(w, h) * 0.03), 1.5, 3)

	-- Ставим прямо на исходное место кнопки прыжка (аккурат под сдвинутым вверх прыжком)
	downBtn.Position = UDim2.fromOffset(originalJumpAbsPos.X, originalJumpAbsPos.Y)
end

-- Привязка удержания к кнопке прыжка (вверх) и кнопке приседа (вниз)
local activeJumpInput = nil
local jumpStateConn = nil
local jumpSizeConn = nil

local activeDownInput = nil
local downStateConn = nil

local function releaseJump()
	if jumpStateConn then
		jumpStateConn:Disconnect()
		jumpStateConn = nil
	end
	activeJumpInput = nil
	goingUp = false
end

local function releaseDown()
	if downStateConn then
		downStateConn:Disconnect()
		downStateConn = nil
	end
	activeDownInput = nil
	goingDown = false
	setDownVisual(false)
end

local function unbindJumpButton()
	if jumpBeganConn then
		jumpBeganConn:Disconnect()
		jumpBeganConn = nil
	end
	if jumpSizeConn then
		jumpSizeConn:Disconnect()
		jumpSizeConn = nil
	end
	boundJumpBtn = nil
	releaseJump()
end

local function bindJumpButton()
	local jumpBtn = getJumpButton()
	if not jumpBtn or jumpBtn == boundJumpBtn then return end

	unbindJumpButton()
	boundJumpBtn = jumpBtn

	-- Адаптация, если кнопка прыжка изменит размер (например, поворот экрана)
	jumpSizeConn = jumpBtn:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if flying then
			positionDownButton()
			shiftJumpButton(true)
		end
	end)

	jumpBeganConn = jumpBtn.InputBegan:Connect(function(input)
		if not flying then return end
		if input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1 then
			releaseJump()
			activeJumpInput = input
			goingUp = true
			jumpStateConn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End
					or input.UserInputState == Enum.UserInputState.Cancel then
					releaseJump()
				end
			end)
		end
	end)
end

-- Удержание кнопки приседа / спуска (точно как TouchJump в Roblox)
downBtn.InputBegan:Connect(function(input)
	if not flying then return end
	if input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1 then
		releaseDown()
		activeDownInput = input
		goingDown = true
		setDownVisual(true)
		downStateConn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End
				or input.UserInputState == Enum.UserInputState.Cancel then
				releaseDown()
			end
		end)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input == activeJumpInput then
		releaseJump()
	end
	if input == activeDownInput then
		releaseDown()
	end
end)

UserInputService.TouchEnded:Connect(function(input)
	if input == activeJumpInput then
		releaseJump()
	end
	if input == activeDownInput then
		releaseDown()
	end
end)

local function updateUI()
	local ti = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	if flying then
		statusLabel.Text = "Активен"
		statusLabel.TextColor3 = COLOR_TEXT
		TweenService:Create(switchBtn, ti, { BackgroundColor3 = COLOR_ON }):Play()
		TweenService:Create(switchKnob, ti, { Position = UDim2.fromOffset(23, 3) }):Play()
		TweenService:Create(mainStroke, ti, { Color = COLOR_ON, Transparency = 0.35 }):Play()
		positionDownButton()
		shiftJumpButton(true)
		downBtn.Visible = true
	else
		statusLabel.Text = "Выключен"
		statusLabel.TextColor3 = COLOR_MUTED
		TweenService:Create(switchBtn, ti, { BackgroundColor3 = COLOR_OFF }):Play()
		TweenService:Create(switchKnob, ti, { Position = UDim2.fromOffset(3, 3) }):Play()
		TweenService:Create(mainStroke, ti, { Color = COLOR_BORDER, Transparency = 0.3 }):Play()
		downBtn.Visible = false
		shiftJumpButton(false)
	end
end

local function stopFly()
	flying = false
	goingUp = false
	goingDown = false
	currentVelocity = Vector3.zero

	releaseJump()
	releaseDown()
	unbindJumpButton()

	if renderConn then
		renderConn:Disconnect()
		renderConn = nil
	end
	if linearVelocity then
		linearVelocity:Destroy()
		linearVelocity = nil
	end
	if alignOrientation then
		alignOrientation:Destroy()
		alignOrientation = nil
	end
	if flyAttachment then
		flyAttachment:Destroy()
		flyAttachment = nil
	end

	local character = player.Character
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.PlatformStand = false
		end
	end

	downBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	downBtn.BackgroundTransparency = 0.55
	downStroke.Color = Color3.new(1, 1, 1)
	downStroke.Transparency = 0.65
	updateUI()
end

local function startFly()
	local character = player.Character
	if not character then return end

	local hrp = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not hrp or not humanoid or humanoid.Health <= 0 then return end

	stopFly()
	flying = true
	bindJumpButton()
	positionDownButton()

	local att = Instance.new("Attachment")
	att.Name = "FlyAttachment"
	att.Parent = hrp
	flyAttachment = att

	local lv = Instance.new("LinearVelocity")
	lv.Name = "FlyVelocity"
	lv.Attachment0 = att
	lv.MaxForce = math.huge
	lv.VectorVelocity = Vector3.zero
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = hrp
	linearVelocity = lv

	local ao = Instance.new("AlignOrientation")
	ao.Name = "FlyOrientation"
	ao.Attachment0 = att
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.MaxTorque = math.huge
	ao.Responsiveness = 20
	ao.CFrame = workspace.CurrentCamera.CFrame
	ao.Parent = hrp
	alignOrientation = ao

	humanoid.PlatformStand = true

	renderConn = RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if not cam or not hrp.Parent or humanoid.Health <= 0 then
			stopFly()
			return
		end

		-- Перепривязка если TouchGui пересоздался
		if not boundJumpBtn or not boundJumpBtn.Parent then
			bindJumpButton()
			positionDownButton()
		end

		-- Джойстик на телефоне и WASD на ПК управляют MoveDirection
		local moveDir = humanoid.MoveDirection
		local vertical = 0

		local upPressed = goingUp
		local downPressed = goingDown
		if not UserInputService:GetFocusedTextBox() then
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
				upPressed = true
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
				or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
				downPressed = true
			end
		end

		if upPressed then
			vertical += 1
		end
		if downPressed then
			vertical -= 1
		end

		local combined = Vector3.new(moveDir.X, vertical, moveDir.Z)
		local targetVelocity = combined.Magnitude > 0 and combined.Unit * flySpeed or Vector3.zero

		local alpha = 1 - math.exp(-SMOOTHNESS * dt)
		currentVelocity = currentVelocity:Lerp(targetVelocity, alpha)

		lv.VectorVelocity = currentVelocity
		ao.CFrame = cam.CFrame
	end)

	updateUI()
end

local function toggleFly()
	if flying then
		stopFly()
	else
		startFly()
	end
end

-- Кнопки меню
switchBtn.Activated:Connect(toggleFly)

minusBtn.Activated:Connect(function()
	flySpeed = math.max(MIN_SPEED, flySpeed - SPEED_STEP)
	speedLabel.Text = "Скорость: " .. tostring(flySpeed)
end)

plusBtn.Activated:Connect(function()
	flySpeed = math.min(MAX_SPEED, flySpeed + SPEED_STEP)
	speedLabel.Text = "Скорость: " .. tostring(flySpeed)
end)

-- Сворачивание меню
collapseBtn.Activated:Connect(function()
	collapsed = not collapsed
	content.Visible = not collapsed
	resizeHandle.Visible = not collapsed
	collapseBtn.Text = collapsed and "+" or "–"
	local targetSize = collapsed and MINI_SIZE or currentFullSize
	TweenService:Create(mainFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Size = targetSize,
	}):Play()
end)

-- Обновление позиции кнопки спуска при изменении размера экрана
controlsGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if flying then
		positionDownButton()
	end
end)

-- Сброс при возрождении
player.CharacterAdded:Connect(function()
	stopFly()
end)

-- Перетаскивание меню и изменение размера за треугольник (тач и мышь)
local dragging = false
local dragInput = nil
local dragStart = Vector2.zero
local startPos = UDim2.new()

local resizing = false
local resizeInput = nil
local resizeStart = Vector2.zero
local startSize = UDim2.new()

local function setResizeColor(color, transparency)
	for _, line in ipairs(resizeLines) do
		line.BackgroundColor3 = color
		line.BackgroundTransparency = transparency
	end
end

titleBar.InputBegan:Connect(function(input)
	if resizing then return end
	if input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = true
		dragInput = input
		dragStart = Vector2.new(input.Position.X, input.Position.Y)
		startPos = mainFrame.Position
	end
end)

resizeHandle.InputBegan:Connect(function(input)
	if collapsed then return end
	if input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1 then
		resizing = true
		dragging = false
		dragInput = nil
		resizeInput = input
		resizeStart = Vector2.new(input.Position.X, input.Position.Y)
		startSize = mainFrame.Size
		setResizeColor(COLOR_ON, 0.05)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input == dragInput then
		dragging = false
		dragInput = nil
	end
	if input == resizeInput then
		resizing = false
		resizeInput = nil
		setResizeColor(COLOR_MUTED, 0.25)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Touch
		and input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end

	if resizing then
		local delta = Vector2.new(input.Position.X, input.Position.Y) - resizeStart
		local newWidth = math.clamp(startSize.X.Offset + delta.X, MIN_WIDTH, MAX_WIDTH)
		local newHeight = math.clamp(startSize.Y.Offset + delta.Y, MIN_HEIGHT, MAX_HEIGHT)
		currentFullSize = UDim2.fromOffset(newWidth, newHeight)
		mainFrame.Size = currentFullSize
	elseif dragging then
		local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
		mainFrame.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end
end)
