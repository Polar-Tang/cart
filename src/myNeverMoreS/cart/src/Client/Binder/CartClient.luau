local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CartTypes = require(ReplicatedStorage.Nevermore.Custom.cart.src.Server.Binder.CartTypes)
local Units = require(ReplicatedStorage.Nevermore.Custom.cart.src.Shared.utils.Units)
local CartDriver = {}
CartDriver.__index = CartDriver

function CartDriver.new(cart: Instance)
	local base = cart:WaitForChild("Base")
	local self = setmetatable({
		_cart = cart,
		Inputs = cart:WaitForChild("Inputs"),
		_base = base,
		_hinges = base:WaitForChild("WheelHinges"):GetChildren(),
		_steeringRack = base:WaitForChild("SteeringRack"),
		_springs = base:WaitForChild("Springs"):GetChildren(),
	}, CartDriver)
	return self
end

function CartDriver:update(throttle)
	self:updateEngine(throttle)
	self:updateSteering()
 end

function CartDriver:updateEngine(throttle)
	local currentScale = self._cart:GetScale()
	local currentMass = self._base.AssemblyMass

	-- Apply the calculated throttle
	for _, hinge in self._hinges do
		hinge.MotorMaxTorque = currentMass * 100 * math.sqrt(math.abs(throttle))
		local maxSpeed = self._cart:FindFirstChild("Inputs"):GetAttribute("MaxSpeed")
		assert(maxSpeed)
		assert(typeof(maxSpeed))
		hinge.AngularVelocity = -maxSpeed * throttle
	end

	local velocity = self._base.AssemblyLinearVelocity.Magnitude
	local springFactor = (velocity / currentScale) / 40
	for _, spring in self._springs do
		spring.Stiffness = math.clamp(springFactor, 0.3, 2.0) * currentMass * 60
		spring.Damping = math.clamp(springFactor, 0.3, 2.0) * currentMass * 3
	end
end

function CartDriver.setSteering(self: CartTypes.CartDriver, steering)
	self.Inputs:SetAttribute("steeringInput", steering)
end

function CartDriver.getChassisForwardSpeed(self: CartTypes.CartDriver): number
	local relativeVelocity = self._base.CFrame:VectorToObjectSpace(self._base.AssemblyLinearVelocity)
	local milesPerHour = Units.studsPerSecondToMilesPerHour(-relativeVelocity.Z)
	return milesPerHour
end

function CartDriver.updateSteering(self: CartTypes.CartDriver, throttle)
	-- we get the input the same way as the roblox template
	local steerInput = self.Inputs:GetAttribute("steeringInput")
	local steeringInput = math.clamp(steerInput, -1, 1)

	-- forward max speed and reverse max speed
	local maxSpeed = 120--math.max(70, 30)

	local speed = math.min(self:getChassisForwardSpeed(), maxSpeed)

	local steeringReduction = 0.3
	local steeringFactor = math.max(1 - (speed / maxSpeed) * steeringReduction, 0)
	local steeringAmount = steeringInput * steeringFactor

	if steeringAmount > 0 then
		self._steeringRack.TargetPosition = steeringAmount * self._steeringRack.LowerLimit
	else
		self._steeringRack.TargetPosition = -steeringAmount * self._steeringRack.UpperLimit
	end
end

return CartDriver
