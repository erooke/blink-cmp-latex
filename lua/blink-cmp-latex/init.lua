local async = require("blink.cmp.lib.async")

--- @module 'blink.cmp'
--- @class blink.cmp.Source
local source = {}

---@param symbol Symbol
---@param ctx blink.cmp.Context
---@param s integer
---@param e integer
---@return blink.cmp.CompletionItem
local function symbol_to_item(symbol, ctx, insert_command, s, e)
	local new_text = symbol.symbol

	if insert_command then
		new_text = symbol.command
	end

	return {
		-- Label of the item in the UI
		label = symbol.symbol .. " " .. symbol.command,

		kind = require("blink.cmp.types").CompletionItemKind.Text,

		-- Text to fuzzy match against
		filterText = symbol.command,
		--  Text to use for sorting
		sortText = symbol.command,

		-- Text to be inserted when accepting the item using ONE of:
		textEdit = {
			newText = new_text,
			range = {
				start = { line = ctx.cursor[1] - 1, character = s },
				["end"] = { line = ctx.cursor[1] - 1, character = e },
			},
		},
	}
end

-- `opts` table comes from `sources.providers.your_provider.opts`
-- You may also accept a second argument `config`, to get the full
-- `sources.providers.your_provider` table
function source.new(opts)
	vim.validate("blink-cmp-latex.opts.insert_command", opts.insert_command, { "boolean", "function" }, true)
	local self = setmetatable({}, { __index = source })
	self.opts = opts
	return self
end

-- Non-alphanumeric characters that trigger the source
function source:get_trigger_characters()
	return { "\\", "^", "_", "{", "}", "(", ")", "/", "+", "-" }
end

local keyword_pattern = [=[.*\zs\\]=] .. [=[[^[:space:]]*]=] .. "$"
local keyword_regex = vim.regex(keyword_pattern)

function source:get_completions(ctx, callback)
	local task = async.task.empty():map(function()
		local cursor_before_line = ctx.line:sub(1, ctx.cursor[2])
		local s, e = keyword_regex:match_str(cursor_before_line)
		if (not s) or not e then
			callback()
		else
			local insert_command = self.opts.insert_command --[[@as boolean|fun(ctx: blink.cmp.Context):boolean]]

			if type(insert_command) == "function" then
				insert_command = insert_command(ctx)
			end

			local items = {}
			for _, symbol in pairs(require("blink-cmp-latex.items")) do
				local item = symbol_to_item(symbol, ctx, insert_command, s, e)
				table.insert(items, item)
			end

			callback({
				items = items,
				is_incomplete_backward = false,
				is_incomplete_forward = false,
			})
		end
	end)

	return function()
		task:cancel()
	end
end

-- Before accepting the item or showing documentation, blink.cmp will call this function
-- so you may avoid calculating expensive fields (i.e. documentation) for only when they're actually needed
function source:resolve(item, callback)
	item = vim.deepcopy(item)

	item.textEdit.newText = item.insertText

	callback(item)
end

-- Called immediately after applying the item's textEdit/insertText
function source:execute(_ctx, _item, callback, default_implementation)
	-- By default, your source must handle the execution of the item itself,
	-- but you may use the default implementation at any time
	default_implementation()

	-- The callback _MUST_ be called once
	callback()
end

return source
