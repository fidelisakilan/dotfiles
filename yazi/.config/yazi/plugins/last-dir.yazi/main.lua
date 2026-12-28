--- @sync entry
local path = os.getenv("HOME") .. "/.local/state/yazi/last-dir"

local function setup(state)
	local f = io.open(path)
	if f then
		state.last = f:read("l")
		f:close()
	end
	ps.sub("cd", function()
		if not state.started then
			state.started = true
			return
		end
		local out = io.open(path, "w")
		if out then
			out:write(tostring(cx.active.current.cwd), "\n")
			out:close()
		end
	end)
end

local function entry(state)
	if state.last then
		ya.emit("cd", { state.last })
	end
end

return { setup = setup, entry = entry }
