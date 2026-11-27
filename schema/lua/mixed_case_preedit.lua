-- The input line shows the letters as typed: "HJ 竹十", not "hj 竹十".
-- lua/mixed_case.lua sends capitals on as small letters, so the
-- dictionary's preedit ("hj 竹十", translator/preedit_format) has them
-- small; this puts the capitals back. Last of the filters.

local typed = require("mixed_case").typed

local F = {}

function F.func(input, env)
	local ctx = env.engine.context
	local cased = typed(ctx)
	if cased == ctx.input or ctx.composition:empty() then
		for cand in input:iter() do
			yield(cand)
		end
		return
	end
	local seg = ctx.composition:back()
	local code = ctx.input:sub(seg.start + 1, seg._end)
	local shown = cased:sub(seg.start + 1, seg._end)
	for cand in input:iter() do
		local p = cand.preedit
		if p:sub(1, #code) == code then
			cand.preedit = shown .. p:sub(#code + 1)
		end
		yield(cand)
	end
end

return F
