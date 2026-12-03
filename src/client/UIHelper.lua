--!strict

local function make(className: string, props: { [string]: any }, parent: Instance): Instance
	local obj = Instance.new(className)
	local propertyTarget = obj :: any
	for key, value in pairs(props) do
		propertyTarget[key] = value
	end
	obj.Parent = parent
	return obj
end

return {
	make = make,
}
