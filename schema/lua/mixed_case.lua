-- Capitals look up like small letters: HQI or Hqi lists 我 as hqi does
-- (Trime's Shift and Caps). Without this, Rime's recognizer takes input
-- starting with a capital as plain English and lists nothing.
--
-- In Chinese mode a capital letter is sent on as its small letter, so the
-- dictionaries, learning, fuzzy Cangjie, radicals and the hint all see
-- small letters. The letters as typed are kept in the context property
-- mixed_cased, and what commits the letters themselves uses them:
-- space/punctuation/digits in mixed_paging.lua ("Hello" + space gives
-- "Hello ") and Return (here).
--
-- Kept only while the input grows or shrinks at its end; an edit in the
-- middle (Left, then a letter) falls back to small letters.

local kRejected, kAccepted, kNoop = 0, 1, 2

local P = {}

-- the input as typed: mixed_cased if it still matches the input
local function typed(ctx)
	local cased = ctx:get_property("mixed_cased")
	if cased ~= "" and cased:lower() == ctx.input then
		return cased
	end
	return ctx.input
end
P.typed = typed

function P.init(env)
	local ctx = env.engine.context
	-- follow the input: letters added or removed at the end keep the case
	env.update_conn = ctx.update_notifier:connect(function(c)
		local cased = c:get_property("mixed_cased")
		local input = c.input
		if cased:lower() == input then
			return
		end
		local low = cased:lower()
		if input:sub(1, #low) == low then
			cased = cased .. input:sub(#low + 1)        -- letters added
		elseif low:sub(1, #input) == input then
			cased = cased:sub(1, #input)                -- BackSpace
		else
			cased = input
		end
		c:set_property("mixed_cased", cased)
	end)
end

function P.fini(env)
	env.update_conn:disconnect()
end

function P.func(key, env)
	local ctx = env.engine.context
	if key:release() or key:ctrl() or key:alt() or key:super()
			or ctx:get_option("ascii_mode") then
		return kNoop
	end
	local code = key.keycode
	if code >= 0x41 and code <= 0x5a then               -- A-Z
		local before, cased = ctx.input, typed(ctx)
		local ch = string.char(code)
		if not env.engine:process_key(KeyEvent(ch:lower())) then
			return kNoop                    -- nothing took it: as before
		end
		if ctx.input == before .. ch:lower() then
			ctx:set_property("mixed_cased", cased .. ch)
		end
		return kAccepted
	end
	-- Return commits the letters (express_editor): as typed
	if key:repr() == "Return" and ctx.input ~= "" then
		local t = typed(ctx)
		if t ~= ctx.input then
			ctx.input = t
		end
	end
	return kNoop
end

return P
