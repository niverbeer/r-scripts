local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local AssistPanel = {}
AssistPanel.__index = AssistPanel

local THEME = {
	Background = Color3.fromRGB(14, 16, 22),
	Titlebar = Color3.fromRGB(19, 22, 30),
	Sidebar = Color3.fromRGB(17, 19, 26),
	Card = Color3.fromRGB(25, 28, 38),
	Hover = Color3.fromRGB(34, 38, 51),
	Accent = Color3.fromRGB(99, 102, 241),
	Green = Color3.fromRGB(52, 211, 153),
	Text = Color3.fromRGB(237, 239, 247),
	Muted = Color3.fromRGB(145, 151, 170),
	Border = Color3.fromRGB(48, 53, 69),
}

local function create(className, properties, parent)
	local object = Instance.new(className)

	for property, value in pairs(properties or {}) do
		object[property] = value
	end

	object.Parent = parent
	return object
end

local function corner(object, radius)
	create("UICorner", {
		CornerRadius = UDim.new(0, radius),
	}, object)
end

local function stroke(object, color)
	create("UIStroke", {
		Color = color or THEME.Border,
		Thickness = 1,
	}, object)
end

function AssistPanel.new()
	local self = setmetatable({}, AssistPanel)

	self.Settings = {
		-- Aim
		AimEnabled = false,
		AimToggleKey = Enum.KeyCode.F,
		AimPart = "Head",
		AimFOV = 180,
		AimMaxDistance = 900,
		AimResponsiveness = 12,
		Prediction = true,
		ProjectileSpeed = 700,

		-- ESP
		ESPEnabled = false,
		ESPToggleKey = Enum.KeyCode.F4,
		ESPBoxes = true,
		ESPHealthBars = true,
		ESPNames = true,
		ESPHideTeammates = false,
		ESPMaxDistance = 2000,
	}

	self.Changed = Instance.new("BindableEvent")
	self._refreshers = {}
	self._connections = {}
	self._bindingKey = nil
	self._activeSlider = nil

	self:_build()
	return self
end

function AssistPanel:Set(key, value)
	if self.Settings[key] == value then
		return
	end

	self.Settings[key] = value
	self.Changed:Fire(key, value)
	self:_refresh()
end

function AssistPanel:_refresh()
	for _, callback in ipairs(self._refreshers) do
		callback()
	end
end

function AssistPanel:_build()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local previous = playerGui:FindFirstChild("AssistPanel")
	if previous then
		previous:Destroy()
	end

	local gui = create("ScreenGui", {
		Name = "AssistPanel",
		ResetOnSpawn = false,
		DisplayOrder = 100,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)

	local main = create("Frame", {
		Size = UDim2.fromOffset(500, 350),
		Position = UDim2.new(0.5, -250, 0.5, -175),
		BackgroundColor3 = THEME.Background,
		BorderSizePixel = 0,
		Active = true,
	}, gui)

	corner(main, 10)
	stroke(main)

	self.ScreenGui = gui
	self.Main = main

	-- Top accent
	create("Frame", {
		Size = UDim2.new(1, -20, 0, 2),
		Position = UDim2.fromOffset(10, 0),
		BackgroundColor3 = THEME.Accent,
		BorderSizePixel = 0,
	}, main)

	local titleBar = create("Frame", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = THEME.Titlebar,
		BorderSizePixel = 0,
		Active = true,
	}, main)

	create("Frame", {
		Position = UDim2.fromOffset(13, 14),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = THEME.Accent,
		BorderSizePixel = 0,
	}, titleBar)

	create("TextLabel", {
		Position = UDim2.fromOffset(38, 7),
		Size = UDim2.fromOffset(200, 18),
		BackgroundTransparency = 1,
		Text = "CONTROL CENTER",
		TextColor3 = THEME.Text,
		TextSize = 13,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, titleBar)

	local status = create("TextLabel", {
		Position = UDim2.fromOffset(38, 24),
		Size = UDim2.fromOffset(200, 13),
		BackgroundTransparency = 1,
		Text = "READY",
		TextColor3 = THEME.Muted,
		TextSize = 10,
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, titleBar)

	local close = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(25, 25),
		BackgroundColor3 = THEME.Card,
		Text = "×",
		TextColor3 = THEME.Text,
		TextSize = 19,
		Font = Enum.Font.GothamMedium,
		BorderSizePixel = 0,
	}, titleBar)

	corner(close, 6)

	close.Activated:Connect(function()
		main.Visible = false
	end)

	-- Sidebar
	create("Frame", {
		Position = UDim2.fromOffset(0, 44),
		Size = UDim2.new(0, 112, 1, -44),
		BackgroundColor3 = THEME.Sidebar,
		BorderSizePixel = 0,
	}, main)

	local aimTab = create("TextButton", {
		Position = UDim2.fromOffset(10, 57),
		Size = UDim2.fromOffset(92, 34),
		BackgroundColor3 = THEME.Accent,
		Text = "AIM",
		TextColor3 = THEME.Text,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		BorderSizePixel = 0,
	}, main)

	local espTab = create("TextButton", {
		Position = UDim2.fromOffset(10, 97),
		Size = UDim2.fromOffset(92, 34),
		BackgroundColor3 = THEME.Card,
		Text = "ESP",
		TextColor3 = THEME.Muted,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		BorderSizePixel = 0,
	}, main)

	corner(aimTab, 6)
	corner(espTab, 6)

	create("TextLabel", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -12),
		Size = UDim2.fromOffset(95, 30),
		BackgroundTransparency = 1,
		Text = "INSERT\nHIDE MENU",
		TextColor3 = THEME.Muted,
		TextSize = 10,
		Font = Enum.Font.Gotham,
	}, main)

	local function makePage()
		local page = create("ScrollingFrame", {
			Position = UDim2.fromOffset(122, 54),
			Size = UDim2.new(1, -132, 1, -64),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = THEME.Accent,
			Visible = false,
		}, main)

		create("UIListLayout", {
			Padding = UDim.new(0, 7),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, page)

		create("UIPadding", {
			PaddingRight = UDim.new(0, 7),
			PaddingBottom = UDim.new(0, 7),
		}, page)

		return page
	end

	local aimPage = makePage()
	local espPage = makePage()

	local function selectPage(selected)
		aimPage.Visible = selected == "Aim"
		espPage.Visible = selected == "ESP"

		aimTab.BackgroundColor3 =
			selected == "Aim" and THEME.Accent or THEME.Card
		aimTab.TextColor3 =
			selected == "Aim" and THEME.Text or THEME.Muted

		espTab.BackgroundColor3 =
			selected == "ESP" and THEME.Accent or THEME.Card
		espTab.TextColor3 =
			selected == "ESP" and THEME.Text or THEME.Muted
	end

	aimTab.Activated:Connect(function()
		selectPage("Aim")
	end)

	espTab.Activated:Connect(function()
		selectPage("ESP")
	end)

	local function makeRow(parent, height)
		local row = create("Frame", {
			Size = UDim2.new(1, 0, 0, height or 36),
			BackgroundColor3 = THEME.Card,
			BorderSizePixel = 0,
		}, parent)

		corner(row, 6)
		return row
	end

	local function makeLabel(row, text)
		create("TextLabel", {
			Position = UDim2.fromOffset(11, 0),
			Size = UDim2.new(1, -100, 1, 0),
			BackgroundTransparency = 1,
			Text = text,
			TextColor3 = THEME.Text,
			TextSize = 12,
			Font = Enum.Font.GothamMedium,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, row)
	end

	local function makeToggle(parent, text, key)
		local row = makeRow(parent, 36)
		makeLabel(row, text)

		local button = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(50, 23),
			BackgroundColor3 = THEME.Hover,
			Text = "",
			BorderSizePixel = 0,
		}, row)

		corner(button, 12)

		local knob = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 3, 0.5, 0),
			Size = UDim2.fromOffset(17, 17),
			BackgroundColor3 = THEME.Text,
			BorderSizePixel = 0,
		}, button)

		corner(knob, 9)

		button.Activated:Connect(function()
			self:Set(key, not self.Settings[key])
		end)

		table.insert(self._refreshers, function()
			local enabled = self.Settings[key]
			button.BackgroundColor3 =
				enabled and THEME.Accent or THEME.Hover

			TweenService:Create(knob, TweenInfo.new(0.12), {
				Position = enabled
					and UDim2.new(1, -20, 0.5, 0)
					or UDim2.new(0, 3, 0.5, 0),
			}):Play()
		end)
	end

	local function makeKeybind(parent, text, key)
		local row = makeRow(parent, 36)
		makeLabel(row, text)

		local button = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(76, 24),
			BackgroundColor3 = THEME.Hover,
			TextColor3 = THEME.Text,
			TextSize = 11,
			Font = Enum.Font.GothamBold,
			BorderSizePixel = 0,
		}, row)

		corner(button, 5)

		button.Activated:Connect(function()
			self._bindingKey = key
			self:_refresh()
		end)

		table.insert(self._refreshers, function()
			button.Text = self._bindingKey == key
				and "PRESS KEY"
				or self.Settings[key].Name
		end)
	end

	local function makeChoice(parent, text, key, choices)
		local row = makeRow(parent, 36)
		makeLabel(row, text)

		local button = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(76, 24),
			BackgroundColor3 = THEME.Hover,
			TextColor3 = THEME.Text,
			TextSize = 11,
			Font = Enum.Font.GothamBold,
			BorderSizePixel = 0,
		}, row)

		corner(button, 5)

		button.Activated:Connect(function()
			local current = table.find(choices, self.Settings[key]) or 1
			self:Set(key, choices[current % #choices + 1])
		end)

		table.insert(self._refreshers, function()
			button.Text = self.Settings[key]
		end)
	end

	local function makeSlider(parent, text, key, min, max, step, suffix)
		local row = makeRow(parent, 51)

		create("TextLabel", {
			Position = UDim2.fromOffset(11, 5),
			Size = UDim2.new(1, -80, 0, 18),
			BackgroundTransparency = 1,
			Text = text,
			TextColor3 = THEME.Text,
			TextSize = 12,
			Font = Enum.Font.GothamMedium,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, row)

		local valueLabel = create("TextLabel", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -11, 0, 5),
			Size = UDim2.fromOffset(80, 18),
			BackgroundTransparency = 1,
			TextColor3 = THEME.Muted,
			TextSize = 11,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Right,
		}, row)

		local bar = create("TextButton", {
			Position = UDim2.fromOffset(11, 32),
			Size = UDim2.new(1, -22, 0, 7),
			BackgroundColor3 = THEME.Hover,
			Text = "",
			BorderSizePixel = 0,
			AutoButtonColor = false,
		}, row)

		corner(bar, 4)

		local fill = create("Frame", {
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = THEME.Accent,
			BorderSizePixel = 0,
		}, bar)

		corner(fill, 4)

		local function updateFromX(x)
			local alpha = math.clamp(
				(x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X,
				0,
				1
			)

			local raw = min + (max - min) * alpha
			local value = min + math.floor((raw - min) / step + 0.5) * step
			self:Set(key, math.clamp(value, min, max))
		end

		bar.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				self._activeSlider = updateFromX
				updateFromX(input.Position.X)
			end
		end)

		table.insert(self._refreshers, function()
			local value = self.Settings[key]
			local alpha = (value - min) / (max - min)

			fill.Size = UDim2.fromScale(alpha, 1)
			valueLabel.Text = tostring(value) .. (suffix or "")
		end)
	end

	-- Aim tab
	makeToggle(aimPage, "Enable aim assist", "AimEnabled")
	makeKeybind(aimPage, "Aim toggle key", "AimToggleKey")
	makeChoice(aimPage, "Target part", "AimPart", {"Head", "Torso"})
	makeToggle(aimPage, "Movement prediction", "Prediction")
	makeSlider(aimPage, "Target FOV", "AimFOV", 20, 600, 5, " px")
	makeSlider(aimPage, "Maximum distance", "AimMaxDistance", 100, 2000, 50, " st")
	makeSlider(aimPage, "Responsiveness", "AimResponsiveness", 1, 25, 1)
	makeSlider(aimPage, "Projectile speed", "ProjectileSpeed", 50, 2000, 25)

	-- ESP tab
	makeToggle(espPage, "Enable ESP", "ESPEnabled")
	makeKeybind(espPage, "ESP toggle key", "ESPToggleKey")
	makeToggle(espPage, "Boxes", "ESPBoxes")
	makeToggle(espPage, "Health bars", "ESPHealthBars")
	makeToggle(espPage, "Names and distance", "ESPNames")
	makeToggle(espPage, "Hide teammates", "ESPHideTeammates")
	makeSlider(espPage, "Render distance", "ESPMaxDistance", 100, 5000, 100, " st")

	table.insert(self._refreshers, function()
		status.Text = (
			self.Settings.AimEnabled or self.Settings.ESPEnabled
		) and "ACTIVE" or "READY"
	end)

	-- Dragging and sliders
	local dragging = false
	local dragStart = Vector3.zero
	local startPosition = main.Position

	titleBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			dragStart = input.Position
			startPosition = main.Position
		end
	end)

	table.insert(self._connections, UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			if self._activeSlider then
				self._activeSlider(input.Position.X)
			end

			if dragging then
				local delta = input.Position - dragStart
				main.Position = UDim2.new(
					startPosition.X.Scale,
					startPosition.X.Offset + delta.X,
					startPosition.Y.Scale,
					startPosition.Y.Offset + delta.Y
				)
			end
		end
	end))

	table.insert(self._connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
			self._activeSlider = nil
		end
	end))

	table.insert(self._connections, UserInputService.InputBegan:Connect(function(input, processed)
		if self._bindingKey then
			if input.UserInputType ~= Enum.UserInputType.Keyboard then
				return
			end

			local binding = self._bindingKey
			self._bindingKey = nil

			if input.KeyCode ~= Enum.KeyCode.Escape
				and input.KeyCode ~= Enum.KeyCode.Insert
				and input.KeyCode ~= Enum.KeyCode.Unknown
			then
				self:Set(binding, input.KeyCode)
			else
				self:_refresh()
			end

			return
		end

		if processed then
			return
		end

		if input.KeyCode == Enum.KeyCode.Insert then
			main.Visible = not main.Visible
		elseif input.KeyCode == self.Settings.AimToggleKey then
			self:Set("AimEnabled", not self.Settings.AimEnabled)
		elseif input.KeyCode == self.Settings.ESPToggleKey then
			self:Set("ESPEnabled", not self.Settings.ESPEnabled)
		end
	end))

	selectPage("Aim")
	self:_refresh()
end

function AssistPanel:Destroy()
	for _, connection in ipairs(self._connections) do
		connection:Disconnect()
	end

	self.ScreenGui:Destroy()
	self.Changed:Destroy()
end

return AssistPanel
