--- @module 'blink.cmp'
--- @class blink.cmp.Source
local source = {}

---@param ctx blink.cmp.Context
local function trigger_length(ctx)
	if ctx.trigger.initial_character == "\\" then
		return 1
	end

	if string.find(ctx.line, "^\\%^", ctx.bounds.start_col - 2) then
		return 2
	end

	if string.find(ctx.line, "^\\%S/", ctx.bounds.start_col - 3) then
		return 3
	end

	return 0
end

---@param ctx blink.cmp.Context
---@return blink.cmp.CompletionItem
local function symbol_to_item(symbol, ctx, insert_command, prefix_len)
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
				start = { line = ctx.cursor[1] - 1, character = ctx.bounds.start_col - prefix_len },
				["end"] = { line = ctx.cursor[1] - 1, character = ctx.cursor[2] },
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
	return { "\\", "^", "/" }
end

function source:get_completions(ctx, callback)
	-- ctx (context) contains the current keyword, cursor position, bufnr, etc.

	-- You should never filter items based on the keyword, since blink.cmp will
	-- do this for you

	--- @type lsp.CompletionItem[]
	local items = {}

	local prefix_len = trigger_length(ctx)

	local insert_command

	if type(self.opts.insert_command) == "function" then
		insert_command = self.opts.insert_command(ctx)
	else
		insert_command = self.opts.insert_command
	end

	if prefix_len > 0 then
		for _, symbol in pairs(require("blink-cmp-latex.items")) do
			local item = symbol_to_item(symbol, ctx, insert_command, prefix_len + 1)
			table.insert(items, item)
		end
	end

	-- The callback _MUST_ be called at least once. The first time it's called,
	-- blink.cmp will show the results in the completion menu. Subsequent calls
	-- will append the results to the menu to support streaming results.
	callback({
		items = items,
		is_incomplete_backward = false,
		is_incomplete_forward = false,
	})

	-- Return a function which cancels the request
	-- If you have long running requests, it's essential you support cancellation
	return function() end
end

-- Before accepting the item or showing documentation, blink.cmp will call this function
-- so you may avoid calculating expensive fields (i.e. documentation) for only when they're actually needed
function source:resolve(item, callback)
	item = vim.deepcopy(item)

	item.textEdit.newText = item.insertText

	callback(item)
end

-- Called immediately after applying the item's textEdit/insertText
function source:execute(ctx, item, callback, default_implementation)
	-- By default, your source must handle the execution of the item itself,
	-- but you may use the default implementation at any time
	default_implementation()

	-- The callback _MUST_ be called once
	callback()
end

return source
