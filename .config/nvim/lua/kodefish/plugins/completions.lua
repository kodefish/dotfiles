-- Completion: blink.cmp, with LuaSnip snippets.

-- ty (as of 1.2.0) leaves names defined in the current file out of some
-- completion lists, e.g. inside a class's bases: `class Load(Spec` doesn't offer
-- the `Spec` class defined above. Add classes, functions and module-level
-- variables from the file that ty left out, found with treesitter.
local python_defs_query = [[
  (class_definition name: (identifier) @class)
  (function_definition name: (identifier) @function)
  (module (expression_statement (assignment left: (identifier) @variable)))
]]
-- Whether the text before the cursor on this line ends inside a string or a
-- comment. Tracks single, double and triple quotes (prefixes such as f or r come
-- before the quote, so they need no handling) and # outside strings. Needed for
-- strings still being typed: until the closing quote exists, treesitter doesn't
-- see a string there.
local function line_in_string_or_comment(before)
	local quote -- the open quote, if inside a string
	local fstring = false -- whether that string is an f-string
	local depth = 0 -- open { } in an f-string: code, not string
	local i = 1
	while i <= #before do
		local c = before:sub(i, i)
		if quote and depth > 0 then
			if c == "{" then
				depth = depth + 1
			elseif c == "}" then
				depth = depth - 1
			end
		elseif quote then
			if fstring and c == "{" then
				if before:sub(i + 1, i + 1) == "{" then
					i = i + 1 -- {{ is a literal brace
				else
					depth = 1
				end
			elseif c == "\\" then
				i = i + 1 -- skip the escaped character
			elseif before:sub(i, i + #quote - 1) == quote then
				i = i + #quote - 1
				quote = nil
			end
		elseif c == "#" then
			return true
		elseif c == '"' or c == "'" then
			-- prefix letters (f, rf, Rb...) right before the quote
			fstring = before:sub(1, i - 1):match("[%a_]*$"):lower():find("f") ~= nil
			quote = before:sub(i, i + 2) == c:rep(3) and c:rep(3) or c
			i = i + #quote - 1
		end
		i = i + 1
	end
	return quote ~= nil and depth == 0
end

-- Whether the cursor is in a string or comment: the menu doesn't open on its
-- own in docstrings, comments and string literals
local function in_string_or_comment()
	local row, col = unpack(vim.api.nvim_win_get_cursor(0))
	-- Python syntax only: elsewhere # and quotes mean other things (# is Lua's length
	-- operator, apostrophes in prose aren't strings)
	if vim.bo.filetype == "python" and line_in_string_or_comment(vim.api.nvim_get_current_line():sub(1, col)) then
		return true
	end
	-- Strings and docstrings spanning several lines, by the highlight captures there
	local ok, captures = pcall(vim.treesitter.get_captures_at_pos, 0, row - 1, math.max(col - 1, 0))
	if not ok then
		return false
	end
	for _, c in ipairs(captures) do
		if c.capture:match("^string") or c.capture:match("^comment") then
			return true
		end
	end
	return false
end

local kinds = vim.lsp.protocol.CompletionItemKind
local capture_kind = { class = kinds.Class, ["function"] = kinds.Function, variable = kinds.Variable }

local function add_missing_python_defs(ctx, items)
	if vim.bo[ctx.bufnr].filetype ~= "python" or #items == 0 then
		return items
	end
	-- Not after a dot: `obj.Sp` completes attributes, not names from this file
	if ctx.line:sub(1, ctx.bounds.start_col - 1):match("%.%s*$") then
		return items
	end
	local ok, parser = pcall(vim.treesitter.get_parser, ctx.bufnr, "python")
	if not ok or not parser then
		return items
	end
	local tree = parser:parse()[1]
	local query = vim.treesitter.query.parse("python", python_defs_query)
	local have = {}
	for _, item in ipairs(items) do
		have[item.label] = true
	end
	-- The source fields blink.cmp set on ty's items, which the menu needs to draw
	local first = items[1]
	for id, node in query:iter_captures(tree:root(), ctx.bufnr) do
		local name = vim.treesitter.get_node_text(node, ctx.bufnr)
		if not have[name] then
			have[name] = true
			table.insert(items, {
				label = name,
				kind = capture_kind[query.captures[id]],
				labelDetails = { description = "this file" },
				source_id = first.source_id,
				source_name = first.source_name,
				cursor_column = first.cursor_column,
				score_offset = 0,
			})
		end
	end
	return items
end
return {
	"saghen/blink.cmp",
	version = "1.*", -- release tags ship a prebuilt fuzzy matcher, so no Rust toolchain is needed
	event = { "InsertEnter", "CmdlineEnter" },
	dependencies = {
		{
			"L3MON4D3/LuaSnip", -- snippet engine
			dependencies = {
				"rafamadriz/friendly-snippets", -- set of preconfigured snippets for different languages
			},
			config = function()
				require("luasnip.loaders.from_vscode").lazy_load()
			end,
		},
	},
	opts = {
		keymap = {
			preset = "none",
			["<C-k>"] = { "select_prev", "fallback" }, -- previous suggestion
			["<C-j>"] = { "select_next", "fallback" }, -- next suggestion
			["<C-b>"] = { "scroll_documentation_up", "fallback" }, -- scroll docs backwards
			["<C-f>"] = { "scroll_documentation_down", "fallback" }, -- scroll docs forwards
			["<C-Space>"] = { "show", "show_documentation", "hide_documentation" }, -- show completions, then toggle docs
			["<C-e>"] = { "hide", "fallback" }, -- close completion window
			["<CR>"] = { "accept", "fallback" },
			["<Tab>"] = { "snippet_forward", "fallback" }, -- next snippet placeholder
			["<S-Tab>"] = { "snippet_backward", "fallback" }, -- previous snippet placeholder
		},

		snippets = { preset = "luasnip" },

		appearance = {
			nerd_font_variant = "mono", -- the terminal font is a Nerd Font Mono
		},

		completion = {
			-- The first item is highlighted, so <CR> accepts it, as with nvim-cmp's select = true
			list = { selection = { preselect = true, auto_insert = false } },
			menu = {
				-- Opens on its own once 2 characters of a word are typed (also after a dot),
				-- and never in strings and comments. ctrl+space opens it at any time.
				auto_show = function(ctx)
					return #ctx.get_keyword() >= 2 and not in_string_or_comment()
				end,
				-- ...and only after a 250 ms pause in typing (each keystroke restarts the wait),
				-- so it doesn't flicker while typing. ctrl+space skips the wait.
				auto_show_delay_ms = 250,
				border = "rounded",
				max_height = 12,
				-- Fixed width, so the menu doesn't jump as you type
				min_width = 40,
				draw = {
					columns = {
						{ "kind_icon" },
						{ "label", "label_description", gap = 1 },
						{ "source_name" },
					},
					components = {
						-- Long auto-import paths are cut short instead of widening the menu
						label_description = { width = { max = 30 } },
						source_name = {
							text = function(ctx)
								return "[" .. ctx.source_name .. "]"
							end,
						},
					},
				},
			},
			documentation = {
				-- Only on request (ctrl+space while the menu is open), as in VS Code
				auto_show = false,
				-- Long signatures (e.g. every overload of a function) push the description
				-- out of view: drop them when there is a description to show instead.
				-- The argument hints still show the signature while typing the call.
				draw = function(opts)
					local detail = opts.item.detail
					if detail and #detail > 120 and opts.item.documentation then
						return opts.default_implementation({ detail = {} })
					end
					opts.default_implementation()
				end,
				window = { border = "rounded", max_width = 80, max_height = 15 },
			},
			-- Show what a function will expand to, greyed out, before accepting it
			ghost_text = { enabled = true, show_without_menu = false },
		},

		-- Argument hints while typing a call
		signature = { enabled = true, window = { border = "rounded" } },

		sources = {
			default = { "lazydev", "lsp", "path", "snippets", "buffer" },
			providers = {
				-- Neovim's Lua API in config files, ranked above lua_ls's own items
				lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
				lsp = {
					transform_items = function(ctx, items)
						local kept, index_of = {}, {}
						for _, item in ipairs(items) do
							-- Rank auto-import suggestions (names not yet imported) below names
							-- already in scope. Python servers such as ty offer them from every
							-- installed package, which otherwise floods the top of the list.
							local auto_import = item.additionalTextEdits ~= nil and #item.additionalTextEdits > 0
							if auto_import then
								item.score_offset = (item.score_offset or 0) - 5
							end
							-- Drop duplicates: ty can offer the same thing both as an import and as
							-- a name already in scope. Keep the in-scope one, which needs no import.
							local key = table.concat({ item.label, tostring(item.kind), item.detail or "" }, "\0")
							local i = index_of[key]
							if not i then
								table.insert(kept, item)
								index_of[key] = #kept
							elseif not auto_import then
								kept[i] = item
							end
						end
						return add_missing_python_defs(ctx, kept)
					end,
				},
				snippets = {
					min_keyword_length = 2, -- snippets only after 2 chars
					score_offset = -3, -- below language server matches that fit as well
					-- Not after a dot: `value.s` completes the object's methods
					should_show_items = function(ctx)
						return not ctx.line:sub(1, ctx.bounds.start_col - 1):match("%.$")
					end,
				},
				buffer = { min_keyword_length = 3 }, -- buffer words only after 3 chars
			},
		},

		fuzzy = {
			implementation = "prefer_rust_with_warning",
			-- No typo tolerance: every typed letter must appear, in order ("sim" never matches "import")
			max_typos = function()
				return 0
			end,
			-- Exact matches first, then fuzzy score, then the language server's own ordering
			sorts = { "exact", "score", "sort_text" },
		},

		cmdline = { enabled = true },
	},
	opts_extend = { "sources.default" },
}
