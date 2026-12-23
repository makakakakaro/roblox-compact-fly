local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Настройки
local DEFAULT_SPEED = 60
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
local globalConns = {}

-- Цвета
local COLOR_BG = Color3.fromRGB(20, 22, 30)
local COLOR_BORDER = Color3.fromRGB(65, 72, 95)
local COLOR_TEXT = Color3.fromRGB(238, 241, 248)
local COLOR_MUTED = Color3.fromRGB(150, 160, 185)
local COLOR_OFF = Color3.fromRGB(52, 57, 74)
local COLOR_ON = Color3.fromRGB(56, 196, 134)
local COLOR_BTN = Color3.fromRGB(36, 40, 56)
local COLOR_DANGER = Color3.fromRGB(220, 74, 88)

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

local FULL_SIZE = UDim2.fromOffset(196, 94)
local MINI_SIZE = UDim2.fromOffset(150, 32)
local MIN_WIDTH = 168
local MIN_HEIGHT = 86
local MAX_WIDTH = 340
local MAX_HEIGHT = 220
local SPEED_STEP = 10
local MIN_SPEED = 1
local currentFullSize = FULL_SIZE

local mainFrame = Instance.new("Frame")
mainFrame.Name = "Main"
mainFrame.Size = FULL_SIZE
mainFrame.Position = UDim2.new(0.5, -98, 0.12, 0)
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
titleLabel.Size = UDim2.new(1, -72, 1, 0)
titleLabel.Position = UDim2.fromOffset(12, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.GothamSemibold
titleLabel.Text = "Полёт"
titleLabel.TextColor3 = COLOR_TEXT
titleLabel.TextSize = 12
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

local function makeHeaderButton(text, xOffset, bgColor)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(24, 22)
	btn.Position = UDim2.new(1, xOffset, 0, 5)
	btn.BackgroundColor3 = bgColor
	btn.Font = Enum.Font.GothamBold
	btn.Text = text
	btn.TextColor3 = COLOR_TEXT
	btn.TextSize = 13
	btn.AutoButtonColor = false
	btn.Parent = titleBar

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = btn
	return btn
end

local collapseBtn = makeHeaderButton("–", -58, COLOR_BTN)
local closeBtn = makeHeaderButton("×", -30, COLOR_BTN)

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

-- Скорость (без верхнего лимита + ручной ввод)
local speedLabel = Instance.new("TextLabel")
speedLabel.AnchorPoint = Vector2.new(0, 0.5)
speedLabel.Size = UDim2.fromOffset(58, 22)
speedLabel.Position = UDim2.new(0, 12, 0.72, 0)
speedLabel.BackgroundTransparency = 1
speedLabel.Font = Enum.Font.Gotham
speedLabel.Text = "Скорость:"
speedLabel.TextColor3 = COLOR_MUTED
speedLabel.TextSize = 11
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.Parent = content

local speedBox = Instance.new("TextBox")
speedBox.AnchorPoint = Vector2.new(0, 0.5)
speedBox.Size = UDim2.fromOffset(44, 20)
speedBox.Position = UDim2.new(0, 68, 0.72, 0)
speedBox.BackgroundColor3 = COLOR_BTN
speedBox.Font = Enum.Font.GothamSemibold
speedBox.Text = tostring(flySpeed)
speedBox.PlaceholderText = "60"
speedBox.TextColor3 = COLOR_TEXT
speedBox.TextSize = 11
speedBox.ClearTextOnFocus = false
speedBox.Parent = content

local speedBoxCorner = Instance.new("UICorner")
speedBoxCorner.CornerRadius = UDim.new(0, 6)
speedBoxCorner.Parent = speedBox

local function makeContentButton(text, pos)
	local btn = Instance.new("TextButton")
	btn.AnchorPoint = Vector2.new(1, 0.5)
	btn.Size = UDim2.fromOffset(24, 22)
	btn.Position = pos
	btn.BackgroundColor3 = COLOR_BTN
	btn.Font = Enum.Font.GothamBold
	btn.Text = text
	btn.TextColor3 = COLOR_TEXT
	btn.TextSize = 12
	btn.AutoButtonColor = false
	btn.Parent = content

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 7)
	c.Parent = btn
	return btn
end

local minusBtn = makeContentButton("-", UDim2.new(1, -40, 0.72, 0))
local plusBtn = makeContentButton("+", UDim2.new(1, -12, 0.72, 0))

-- Модальное предупреждение перед закрытием насовсем
local confirmFrame = Instance.new("Frame")
confirmFrame.Name = "ConfirmClose"
confirmFrame.AnchorPoint = Vector2.new(0.5, 0.5)
confirmFrame.Size = UDim2.fromOffset(220, 102)
confirmFrame.Position = UDim2.fromScale(0.5, 0.5)
confirmFrame.BackgroundColor3 = COLOR_BG
confirmFrame.BackgroundTransparency = 0.04
confirmFrame.BorderSizePixel = 0
confirmFrame.Active = true
confirmFrame.Visible = false
confirmFrame.ZIndex = 20
confirmFrame.Parent = screenGui

local confirmCorner = Instance.new("UICorner")
confirmCorner.CornerRadius = UDim.new(0, 12)
confirmCorner.Parent = confirmFrame

local confirmStroke = Instance.new("UIStroke")
confirmStroke.Color = COLOR_DANGER
confirmStroke.Thickness = 1.2
confirmStroke.Transparency = 0.25
confirmStroke.Parent = confirmFrame

local confirmTitle = Instance.new("TextLabel")
confirmTitle.Size = UDim2.new(1, -20, 0, 22)
confirmTitle.Position = UDim2.fromOffset(10, 10)
confirmTitle.BackgroundTransparency = 1
confirmTitle.Font = Enum.Font.GothamSemibold
confirmTitle.Text = "Закрыть меню?"
confirmTitle.TextColor3 = COLOR_TEXT
confirmTitle.TextSize = 13
confirmTitle.ZIndex = 21
confirmTitle.Parent = confirmFrame

local confirmDesc = Instance.new("TextLabel")
confirmDesc.Size = UDim2.new(1, -20, 0, 20)
confirmDesc.Position = UDim2.fromOffset(10, 32)
confirmDesc.BackgroundTransparency = 1
confirmDesc.Font = Enum.Font.Gotham
confirmDesc.Text = "Полёт будет отключён"
confirmDesc.TextColor3 = COLOR_MUTED
confirmDesc.TextSize = 11
confirmDesc.ZIndex = 21
confirmDesc.Parent = confirmFrame

local function makeConfirmButton(text, xPos, bgColor)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(92, 28)
	btn.Position = UDim2.new(0, xPos, 1, -38)
	btn.BackgroundColor3 = bgColor
	btn.Font = Enum.Font.GothamSemibold
	btn.Text = text
	btn.TextColor3 = COLOR_TEXT
	btn.TextSize = 12
	btn.AutoButtonColor = false
	btn.ZIndex = 21
	btn.Parent = confirmFrame

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = btn
	return btn
end

local cancelCloseBtn = makeConfirmButton("Отмена", 12, COLOR_BTN)
local confirmCloseBtn = makeConfirmButton("Закрыть", 116, COLOR_DANGER)

-- Масштабирование элементов меню при изменении размера
local switchWidth = 44
local switchHeight = 24
local knobSize = 18
local knobPad = 3

local function applyMenuScale(width, height, isCollapsed)
	local s = isCollapsed and 1 or math.clamp(math.min(width / 196, height / 94), 0.85, 1.85)

	local titleH = math.round(32 * s)
	local padX = math.round(12 * s)
	titleBar.Size = UDim2.new(1, 0, 0, titleH)
	titleLabel.Position = UDim2.fromOffset(padX, 0)
	titleLabel.TextSize = math.round(12 * s)

	local btnW = math.round(24 * s)
	local btnH = math.round(22 * s)
	local btnGap = math.round(4 * s)
	local rightPad = math.round(6 * s)
	local btnY = math.floor((titleH - btnH) * 0.5)

	closeBtn.Size = UDim2.fromOffset(btnW, btnH)
	closeBtn.Position = UDim2.new(1, -(btnW + rightPad), 0, btnY)
	closeBtn.TextSize = math.round(13 * s)

	collapseBtn.Size = UDim2.fromOffset(btnW, btnH)
	collapseBtn.Position = UDim2.new(1, -(btnW * 2 + btnGap + rightPad), 0, btnY)
	collapseBtn.TextSize = math.round(13 * s)

	titleLabel.Size = UDim2.new(1, -(btnW * 2 + btnGap + rightPad + padX + math.round(8 * s)), 1, 0)
	content.Size = UDim2.new(1, 0, 1, -titleH)
	content.Position = UDim2.fromOffset(0, titleH)
	divider.Size = UDim2.new(1, -padX * 2, 0, 1)
	divider.Position = UDim2.fromOffset(padX, 0)

	switchWidth = math.round(44 * s)
	switchHeight = math.round(24 * s)
	knobPad = math.max(2, math.round(3 * s))
	knobSize = switchHeight - knobPad * 2

	switchBtn.Size = UDim2.fromOffset(switchWidth, switchHeight)
	switchBtn.Position = UDim2.new(1, -padX, 0.28, 0)
	switchKnob.Size = UDim2.fromOffset(knobSize, knobSize)
	switchKnob.Position = flying
		and UDim2.fromOffset(switchWidth - knobSize - knobPad, knobPad)
		or UDim2.fromOffset(knobPad, knobPad)

	statusLabel.Position = UDim2.new(0, padX, 0.28, 0)
	statusLabel.Size = UDim2.new(1, -(switchWidth + padX * 2 + 8), 0, math.round(24 * s))
	statusLabel.TextSize = math.round(12 * s)

	local spBtnW = math.round(24 * s)
	local spBtnH = math.round(22 * s)
	local spGap = math.round(4 * s)

	plusBtn.Size = UDim2.fromOffset(spBtnW, spBtnH)
	plusBtn.Position = UDim2.new(1, -padX, 0.72, 0)
	plusBtn.TextSize = math.round(12 * s)

	minusBtn.Size = UDim2.fromOffset(spBtnW, spBtnH)
	minusBtn.Position = UDim2.new(1, -(padX + spBtnW + spGap), 0.72, 0)
	minusBtn.TextSize = math.round(12 * s)

	local lblW = math.round(56 * s)
	speedLabel.Position = UDim2.new(0, padX, 0.72, 0)
	speedLabel.Size = UDim2.fromOffset(lblW, spBtnH)
	speedLabel.TextSize = math.round(11 * s)

	local boxX = padX + lblW + math.round(2 * s)
	local boxW = math.max(math.round(36 * s), width - boxX - (padX + spBtnW * 2 + spGap + math.round(6 * s)))
	speedBox.Position = UDim2.new(0, boxX, 0.72, 0)
	speedBox.Size = UDim2.fromOffset(boxW, math.round(20 * s))
	speedBox.TextSize = math.round(11 * s)
end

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

-- Кнопка приседа / спуска (копия нативной кнопки прыжка Roblox, перевёрнутая на 180°)
local downBtn = Instance.new("ImageButton")
downBtn.Name = "CrouchDownButton"
downBtn.Size = UDim2.fromOffset(70, 70)
downBtn.Position = UDim2.new(1, -90, 1, -80)
downBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
downBtn.BackgroundTransparency = 1
downBtn.Image = "rbxasset://textures/ui/Input/TouchControlsSheetV2.png"
downBtn.ImageRectOffset = Vector2.new(1, 146)
downBtn.ImageRectSize = Vector2.new(144, 144)
downBtn.ImageTransparency = 0
downBtn.Rotation = 180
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
downStroke.Transparency = 1
downStroke.Parent = downBtn

local downFallbackIcon = Instance.new("TextLabel")
downFallbackIcon.Size = UDim2.fromScale(1, 1)
downFallbackIcon.BackgroundTransparency = 1
downFallbackIcon.Font = Enum.Font.GothamBold
downFallbackIcon.Text = "▲" -- при Rotation = 180 отображается как ▼
downFallbackIcon.TextColor3 = Color3.new(1, 1, 1)
downFallbackIcon.TextTransparency = 0.15
downFallbackIcon.TextSize = 28
downFallbackIcon.Visible = false
downFallbackIcon.Parent = downBtn

local useNativeJumpSprite = true
local normalRectOffset = Vector2.new(1, 146)
local pressedRectOffset = Vector2.new(146, 146)
local normalImageColor = Color3.new(1, 1, 1)
local normalImageTransparency = 0

local function syncDownAppearance(jumpBtn)
	if jumpBtn and jumpBtn:IsA("ImageButton") and jumpBtn.Image ~= "" then
		useNativeJumpSprite = true
		downBtn.BackgroundTransparency = 1
		downStroke.Transparency = 1
		downFallbackIcon.Visible = false

		downBtn.Image = jumpBtn.Image
		downBtn.ScaleType = jumpBtn.ScaleType
		downBtn.SliceCenter = jumpBtn.SliceCenter
		downBtn.SliceScale = jumpBtn.SliceScale
		downBtn.ImageRectSize = jumpBtn.ImageRectSize

		normalImageColor = jumpBtn.ImageColor3
		normalImageTransparency = jumpBtn.ImageTransparency
		normalRectOffset = jumpBtn.ImageRectOffset

		-- Стандартный спрайтлист Roblox TouchControlsSheetV2
		if jumpBtn.ImageRectOffset == Vector2.new(1, 146)
			and jumpBtn.ImageRectSize == Vector2.new(144, 144) then
			pressedRectOffset = Vector2.new(146, 146)
		elseif jumpBtn.ImageRectOffset == Vector2.new(146, 146)
			and jumpBtn.ImageRectSize == Vector2.new(144, 144) then
			normalRectOffset = Vector2.new(1, 146)
			pressedRectOffset = Vector2.new(146, 146)
		else
			pressedRectOffset = normalRectOffset
		end

		downBtn.ImageColor3 = normalImageColor
		downBtn.ImageTransparency = normalImageTransparency
		downBtn.ImageRectOffset = normalRectOffset
	else
		useNativeJumpSprite = false
		downBtn.Image = ""
		downBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		downBtn.BackgroundTransparency = 0.55
		downStroke.Color = Color3.new(1, 1, 1)
		downStroke.Transparency = 0.65
		downFallbackIcon.Visible = true
	end
end

local function setDownVisual(pressed)
	if useNativeJumpSprite then
		if pressed then
			downBtn.ImageRectOffset = pressedRectOffset
			if pressedRectOffset == normalRectOffset then
				downBtn.ImageTransparency = math.clamp(normalImageTransparency + 0.25, 0, 0.8)
			end
		else
			downBtn.ImageRectOffset = normalRectOffset
			downBtn.ImageTransparency = normalImageTransparency
		end
	else
		if pressed then
			downBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			downBtn.BackgroundTransparency = 0.65
			downStroke.Transparency = 0.25
		else
			downBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
			downBtn.BackgroundTransparency = 0.55
			downStroke.Transparency = 0.65
		end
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
		syncDownAppearance(nil)
		downBtn.Size = UDim2.fromOffset(fallbackSize, fallbackSize)
		downFallbackIcon.TextSize = 28
		downBtn.Position = UDim2.new(1, -90, 1, -80)
		return
	end

	controlsGui.IgnoreGuiInset = touchGui.IgnoreGuiInset
	syncDownAppearance(jumpBtn)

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
	downFallbackIcon.TextSize = math.clamp(math.floor(math.min(w, h) * 0.4), 16, 48)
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

table.insert(globalConns, UserInputService.InputEnded:Connect(function(input)
	if input == activeJumpInput then
		releaseJump()
	end
	if input == activeDownInput then
		releaseDown()
	end
end))

table.insert(globalConns, UserInputService.TouchEnded:Connect(function(input)
	if input == activeJumpInput then
		releaseJump()
	end
	if input == activeDownInput then
		releaseDown()
	end
end))

local function updateUI()
	local ti = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	if flying then
		statusLabel.Text = "Активен"
		statusLabel.TextColor3 = COLOR_TEXT
		TweenService:Create(switchBtn, ti, { BackgroundColor3 = COLOR_ON }):Play()
		TweenService:Create(switchKnob, ti, {
			Position = UDim2.fromOffset(switchWidth - knobSize - knobPad, knobPad),
		}):Play()
		TweenService:Create(mainStroke, ti, { Color = COLOR_ON, Transparency = 0.35 }):Play()
		positionDownButton()
		shiftJumpButton(true)
		downBtn.Visible = true
	else
		statusLabel.Text = "Выключен"
		statusLabel.TextColor3 = COLOR_MUTED
		TweenService:Create(switchBtn, ti, { BackgroundColor3 = COLOR_OFF }):Play()
		TweenService:Create(switchKnob, ti, {
			Position = UDim2.fromOffset(knobPad, knobPad),
		}):Play()
		TweenService:Create(mainStroke, ti, { Color = COLOR_BORDER, Transparency = 0.3 }):Play()
		downBtn.Visible = false
		shiftJumpButton(false)
	end
end

local function clearFlyPhysics()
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
end

local function attachFlyPhysics(targetPart, isSeated, humanoid)
	clearFlyPhysics()

	local att = Instance.new("Attachment")
	att.Name = "FlyAttachment"
	att.Parent = targetPart
	flyAttachment = att

	local lv = Instance.new("LinearVelocity")
	lv.Name = "FlyVelocity"
	lv.Attachment0 = att
	lv.MaxForce = math.huge
	lv.VectorVelocity = currentVelocity
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = targetPart
	linearVelocity = lv

	local ao = Instance.new("AlignOrientation")
	ao.Name = "FlyOrientation"
	ao.Attachment0 = att
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.MaxTorque = math.huge
	ao.Responsiveness = isSeated and 12 or 20
	ao.CFrame = targetPart.CFrame
	ao.Parent = targetPart
	alignOrientation = ao

	humanoid.PlatformStand = not isSeated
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
	clearFlyPhysics()

	local character = player.Character
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.PlatformStand = false
		end
	end

	setDownVisual(false)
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

	local currentSeat = humanoid.SeatPart
	local currentTarget = (currentSeat and (currentSeat.AssemblyRootPart or currentSeat)) or hrp
	attachFlyPhysics(currentTarget, currentSeat ~= nil, humanoid)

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

		-- Адаптация к машинам: переносим физику при посадке/выходе во время полёта
		local seat = humanoid.SeatPart
		local desiredTarget = (seat and (seat.AssemblyRootPart or seat)) or hrp
		if seat ~= currentSeat or desiredTarget ~= currentTarget or not linearVelocity or not linearVelocity.Parent then
			currentSeat = seat
			currentTarget = desiredTarget
			attachFlyPhysics(currentTarget, currentSeat ~= nil, humanoid)
		end

		-- В машине не даём кнопке прыжка случайно высадить персонажа при взлёте
		if currentSeat and humanoid.Jump then
			humanoid.Jump = false
		end

		-- Горизонтальное движение (пешком через MoveDirection, в машине также через ThrottleFloat / SteerFloat)
		local moveDir = humanoid.MoveDirection
		local flatLook = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
		if flatLook.Magnitude > 0.001 then
			flatLook = flatLook.Unit
		else
			flatLook = Vector3.new(0, 0, -1)
		end
		local flatRight = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
		if flatRight.Magnitude > 0.001 then
			flatRight = flatRight.Unit
		else
			flatRight = Vector3.new(1, 0, 0)
		end

		if currentSeat and moveDir.Magnitude < 0.05 and currentSeat:IsA("VehicleSeat") then
			local throttle = currentSeat.ThrottleFloat
			local steer = currentSeat.SteerFloat
			moveDir = flatLook * throttle + flatRight * steer
		end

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

		if linearVelocity and alignOrientation then
			linearVelocity.VectorVelocity = currentVelocity
			if currentSeat then
				-- Машину держим ровно по горизонту в направлении камеры
				alignOrientation.CFrame = CFrame.lookAt(Vector3.zero, flatLook)
			else
				alignOrientation.CFrame = cam.CFrame
			end
		end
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

-- Полное закрытие меню и отключение скрипта
local function destroyAll()
	stopFly()
	if jumpMoveTween then
		jumpMoveTween:Cancel()
		jumpMoveTween = nil
	end
	if movedJumpBtn and movedJumpBtn.Parent and originalJumpPos then
		movedJumpBtn.Position = originalJumpPos
	end
	for _, conn in ipairs(globalConns) do
		if conn.Connected then
			conn:Disconnect()
		end
	end
	table.clear(globalConns)
	screenGui:Destroy()
	controlsGui:Destroy()
end

-- Кнопки меню
switchBtn.Activated:Connect(toggleFly)

minusBtn.Activated:Connect(function()
	flySpeed = math.max(MIN_SPEED, flySpeed - SPEED_STEP)
	speedBox.Text = tostring(flySpeed)
end)

plusBtn.Activated:Connect(function()
	flySpeed = flySpeed + SPEED_STEP
	speedBox.Text = tostring(flySpeed)
end)

speedBox.FocusLost:Connect(function()
	local num = tonumber(speedBox.Text)
	if num and num >= MIN_SPEED then
		flySpeed = math.floor(num)
	end
	speedBox.Text = tostring(flySpeed)
end)

closeBtn.Activated:Connect(function()
	confirmFrame.Visible = true
end)

cancelCloseBtn.Activated:Connect(function()
	confirmFrame.Visible = false
end)

confirmCloseBtn.Activated:Connect(destroyAll)

-- Сворачивание меню
collapseBtn.Activated:Connect(function()
	collapsed = not collapsed
	content.Visible = not collapsed
	resizeHandle.Visible = not collapsed
	collapseBtn.Text = collapsed and "+" or "–"
	local targetSize = collapsed and MINI_SIZE or currentFullSize
	applyMenuScale(targetSize.X.Offset, targetSize.Y.Offset, collapsed)
	TweenService:Create(mainFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Size = targetSize,
	}):Play()
end)

-- Обновление позиции кнопки спуска при изменении размера экрана
table.insert(globalConns, controlsGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if flying then
		positionDownButton()
	end
end))

-- Сброс при возрождении
table.insert(globalConns, player.CharacterAdded:Connect(function()
	stopFly()
end))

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

table.insert(globalConns, UserInputService.InputEnded:Connect(function(input)
	if input == dragInput then
		dragging = false
		dragInput = nil
	end
	if input == resizeInput then
		resizing = false
		resizeInput = nil
		setResizeColor(COLOR_MUTED, 0.25)
	end
end))

table.insert(globalConns, UserInputService.InputChanged:Connect(function(input)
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
		applyMenuScale(newWidth, newHeight, false)
	elseif dragging then
		local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
		mainFrame.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end
end))
