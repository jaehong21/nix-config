-- Rex configuration (https://www.superlogical.com/rex/docs/customize/config)
-- Linked to ~/.config/rex/init.lua by home/jaehong21/programs/rex.nix.
-- Rex does not watch this file: run `rex config check` and `rex config reload` after editing.

local TERM = "com.superlogical.terminal"

-- Return the focused terminal's visible screen as plain text.
local function screen_text(ctx)
	local r = rex.block.call(TERM, "format", {
		block_id = ctx.block_id,
		area = { from = { tag = "active", x = 0, y = 0 } }, -- drop `area` to include scrollback
	})
	if type(r) == "string" then
		return r
	end
	return r and (r.text or r.content or r.data) or ""
end

-- Collect unique matches of `pattern`, most recent (lowest on screen) first.
local function matches(text, pattern)
	local seen, items = {}, {}
	for m in text:gmatch(pattern) do
		if not seen[m] then
			seen[m] = true
			table.insert(items, 1, m)
		end
	end
	return items
end

-- Open URL: like WezTerm QuickSelectArgs + open_with, or kitty's hints kitten.
rex.action({
	name = "open_url",
	title = "Open URL on Screen",
	category = "Hints",
	keywords = "quick select hints link browser",
	run = function(ctx)
		local items = matches(screen_text(ctx), "https?://[^%s)'\"]+")
		if #items == 0 then
			return
		end
		local url = rex.ui.pick({ title = "Open URL", items = items })
		if type(url) == "string" then
			rex.exec({ "open", url })
		end
	end,
})
rex.bind("cmd+o", "open_url")
