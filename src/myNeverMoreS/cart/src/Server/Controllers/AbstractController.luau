local RS = game:GetService("ReplicatedStorage")

local packages = RS.Nevermore.Quenty
local BaseObject = require(packages.baseobject.Shared.BaseObject)
local ControllersTypes = require(script.Parent.ControllersTypes)

local AbstractController = setmetatable({}, BaseObject)
AbstractController.__index = AbstractController

function AbstractController.new(data: ControllersTypes.ControllConstructor)
	local self = setmetatable(BaseObject.new() :: any, AbstractController)

	self._cart = data.cart
	self._root = data.cart.PrimaryPart
	self._seat = data.seat

	-- self._serviceBag = serviceBag

	return self
end

return AbstractController :: ControllersTypes.ControllerBase
