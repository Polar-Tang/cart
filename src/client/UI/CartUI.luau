local Player = game:GetService("Players").LocalPlayer
local UserInputService = game:GetService("UserInputService")

local setThrottle = game.ReplicatedStorage.RemoteEvents.SetThrottle

-- local CartDriver = require(script:WaitForChild("CartDriver"))

local seatConnection = nil
local buttonChangedThrottleConnection = nil
local originalDisplay = nil
local localDisplayCopy = nil
local isKeybasedDriving = false
local driver = nil
local throttleValue = nil
local switchSafetyConnections = nil

local ThrottleAngle = 0
local ThrottleVelocity = 0

local cartGui = Instance.new("ScreenGui")
cartGui.Enabled = false
local imageButton = Instance.new("ImageLabel")
imageButton.Size = UDim2.new(0.6, 0, 0.7, 0)
imageButton.SizeConstraint = Enum.SizeConstraint.RelativeYY
imageButton.AnchorPoint = Vector2.new(1.0, 0.5)
imageButton.Position = UDim2.new(1, -10, 0.6, 0)
imageButton.Parent = cartGui
imageButton.BackgroundTransparency = 1

local camera = Instance.new("Camera")
camera.CFrame = CFrame.fromEulerAnglesXYZ(0, 0, 0.3)
	* CFrame.fromEulerAnglesXYZ(-math.pi / 2, 0, 0)
	* CFrame.new(0, 0, 25)

local viewport = Instance.new("ViewportFrame")
viewport.Size = UDim2.new(1, 0, 1, 0)
viewport.Parent = imageButton
viewport.CurrentCamera = camera
viewport.BackgroundTransparency = 1

camera.Parent = viewport

local THROTTLE_COLOR = BrickColor.new("Really black")

local function makeCube(container, size, pos)
	local part = Instance.new("Part")
	part.Position = pos
	part.Size = size
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.BrickColor = THROTTLE_COLOR
	part.Parent = container
end

local function makeSphere(container, radius, pos)
	local part = Instance.new("Part")
	part.Position = pos
	part.Size = Vector3.new(radius, radius, radius) * 2
	part.Shape = Enum.PartType.Ball
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.BrickColor = THROTTLE_COLOR
	part.Parent = container
end

local model = Instance.new("Model")
makeCube(model, Vector3.new(1.5, 8, 1.5), Vector3.new(0, 3, 0))
makeCube(model, Vector3.new(8, 2, 2), Vector3.new(0, 8, 0))
makeSphere(model, 1.5, Vector3.new(-4, 8, 0))
makeSphere(model, 1.5, Vector3.new(4, 8, 0))
makeCube(viewport, Vector3.new(1, 2, 4), Vector3.new(1.25, 1, 0))
makeCube(viewport, Vector3.new(1, 2, 4), Vector3.new(-1.25, 1, 0))
makeCube(viewport, Vector3.new(3.5, 2, 1), Vector3.new(0, 1, -2.5))
makeCube(viewport, Vector3.new(3.5, 2, 1), Vector3.new(0, 1, 2.5))
makeCube(viewport, Vector3.new(1.5, 0.5, 4), Vector3.new(0, 0, 0))
model.WorldPivot = CFrame.new(0, -2, 0)
model.Parent = viewport

cartGui.Parent = Player.PlayerGui

local ThrottleTarget = 0

function updateLocalSetting(value)
	localDisplayCopy.Throttle.Text = tostring(math.floor(value * 100))
	ThrottleTarget = value
end

function updateRemoteSetting(value)
	setThrottle:FireServer(value)
end

function updateSetting(throttle)
	updateRemoteSetting(throttle)
	updateLocalSetting(throttle)
end

function handleInput(inputObject)
	local fraction = (inputObject.Position.Y - imageButton.AbsolutePosition.Y) / imageButton.AbsoluteSize.Y
	local throttle = 1 - 2 * fraction
	updateSetting(throttle)
end

function isInFrame(inputObject)
	local x = inputObject.Position.X - imageButton.AbsolutePosition.X
	local y = inputObject.Position.Y - imageButton.AbsolutePosition.Y
	if x > 0 and y > 0 and x < imageButton.AbsoluteSize.X and y < imageButton.AbsoluteSize.Y then
		return true
	end
	return false
end

local dragging = false
UserInputService.InputBegan:Connect(function(inputObject, gameProcessedEvent)
	if gameProcessedEvent then
		return
	end
	local mouseAt = UserInputService:GetMouseLocation()
	local ray = workspace.CurrentCamera:ViewportPointToRay(mouseAt.X, mouseAt.Y)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000)
	if hit and hit.Instance:FindFirstChildWhichIsA("ClickDetector") then
		-- Clicked a clickdetector, bail out
		return
	end
	if
		inputObject.UserInputType == Enum.UserInputType.MouseButton1
		or inputObject.UserInputType == Enum.UserInputType.Touch
	then
		if isInFrame(inputObject) then
			dragging = true
			isKeybasedDriving = false
			handleInput(inputObject)
		end
	end
end)
UserInputService.InputEnded:Connect(function(inputObject)
	dragging = false
end)
UserInputService.InputChanged:Connect(function(inputObject, gameProcessedEvent)
	if gameProcessedEvent then
		return
	end
	if dragging then
		handleInput(inputObject)
	end
end)

local function updateThrottle()
	local keyBasedThrottle = 0
	for _, inputObject in ipairs(UserInputService:GetKeysPressed()) do
		local key = inputObject.KeyCode
		if key == Enum.KeyCode.Up or key == Enum.KeyCode.W or key == Enum.KeyCode.KeypadEight then
			keyBasedThrottle += 1
			isKeybasedDriving = true
		elseif key == Enum.KeyCode.Down or key == Enum.KeyCode.S or key == Enum.KeyCode.KeypadTwo then
			keyBasedThrottle -= 1
			isKeybasedDriving = true
		elseif key == Enum.KeyCode.Right or key == Enum.KeyCode.D then
			driver:setSteering(1)
		elseif key == Enum.KeyCode.Left or key == Enum.KeyCode.A then
			driver:setSteering(-1)
		end
	end
	keyBasedThrottle *= 0.5
	if isKeybasedDriving and ThrottleTarget ~= keyBasedThrottle then
		updateSetting(keyBasedThrottle)
	end

	local diff = ThrottleTarget - ThrottleAngle
	local force = diff * 0.1
	ThrottleVelocity += force
	local drag = ThrottleVelocity * 0.3
	if math.abs(drag) > math.abs(ThrottleVelocity) then
		ThrottleVelocity = 0
	else
		ThrottleVelocity -= drag
	end
	ThrottleAngle += ThrottleVelocity
	ThrottleAngle = math.clamp(ThrottleAngle, -1, 1)

	model:PivotTo(CFrame.fromEulerAnglesXYZ(ThrottleAngle * -0.9, 0, 0))
end

local function updateDriving()
	driver:update(ThrottleTarget)
end

local cartIsRunning = false
local updateCartCoroutine = coroutine.create(function()
	while true do
		updateThrottle()
		updateDriving()

		-- Looping behavior
		task.wait()
		if not cartIsRunning then
			coroutine.yield()
		end
	end
end)

-- When we're driving the cart, use our own local copy of the speed display so
-- that it's more responsive.
local function setupLocalDisplay(cart)
	originalDisplay = cart:WaitForChild("Buttons"):WaitForChild("Display"):WaitForChild("SurfaceGui") :: SurfaceGui
	localDisplayCopy = originalDisplay:Clone()
	localDisplayCopy.Parent = originalDisplay.Parent
	originalDisplay.Enabled = false
end

local function teardownLocalDisplay()
	originalDisplay.Enabled = true
	localDisplayCopy:Destroy()
	localDisplayCopy = nil
end

local function setupSwitchSafety(cart)
	switchSafetyConnections = {}
	-- Technically not correct because the castor could not have replicated yet
	-- but that situation is basically impossible
	for _, castor in cart:WaitForChild("Castors"):GetChildren() do
		table.insert(
			switchSafetyConnections,
			castor.Touched:Connect(function(part)
				local state = part:GetAttribute("SwitchToState")
				if state then
					local toMove = part.Parent:FindFirstChild("StateA")
					local target = part.Parent:GetAttribute(state)
					if toMove and target then
						task.spawn(function()
							-- Spam it for a second so that even if replications
							-- come in from the server moving it we keep it in place
							-- until the cart is done traversing the points.
							for i = 1, 60 do
								toMove:PivotTo(target)
								task.wait()
							end
						end)
					else
						warn("Incorrectly setup switch, has SwitchToState but missing StateA!")
					end
				end
			end)
		)
	end
end

local function teardownSwitchSafety()
	for _, connection in switchSafetyConnections do
		connection:Disconnect()
	end
	switchSafetyConnections = nil
end

local function showCartUI(cart)
	isKeybasedDriving = false
	cartIsRunning = true
	cartGui.Enabled = true
	throttleValue = cart:WaitForChild("Throttle")
	ThrottleAngle = throttleValue.Value
	ThrottleVelocity = 0
	setupLocalDisplay(cart)
	buttonChangedThrottleConnection = game.ReplicatedStorage.RemoteEvents.ButtonUpdatedThrottle.OnClientEvent:Connect(
		function(throttle)
			isKeybasedDriving = false
			updateLocalSetting(throttle)
		end
	)
	updateSetting(throttleValue.Value)

	local BinderProviderInitialized = _G.ServiceBag:GetService(_G.BinderProvider)
	local CartDriver = BinderProviderInitialized:Get("Cart") -- here's the character strategy context

	driver = CartDriver:Get(cart)
	setupSwitchSafety(cart)
	task.spawn(updateCartCoroutine)
end

local function hideCartUI()
	buttonChangedThrottleConnection:Disconnect()
	buttonChangedThrottleConnection = nil
	cartIsRunning = false
	cartGui.Enabled = false
	driver = nil
	throttleValue = nil
	teardownSwitchSafety()
	teardownLocalDisplay()
end

type data = {
	cart: Model,
	destroy: boolean,
}
game.ReplicatedStorage.RemoteEvents.CartsOwner.OnClientEvent:Connect(function(data: data)
	if data.destroy then
		hideCartUI()
		return
	end
	showCartUI(data.cart)
end)

local function unCharacter()
	if seatConnection then
		seatConnection:Disconnect()
		seatConnection = nil
	end
end

Player.CharacterRemoving:Connect(unCharacter)
return {}
