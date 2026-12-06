-- Completion: blink.cmp, with LuaSnip snippets.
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
				auto_show = true,
				auto_show_delay_ms = 300,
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
			ghost_text = { enabled = true },
		},

		-- Argument hints while typing a call
		signature = { enabled = true, window = { border = "rounded" } },

		sources = {
			default = { "lazydev", "lsp", "path", "snippets", "buffer" },
			providers = {
				-- Neovim's Lua API in config files, ranked above lua_ls's own items
				lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
				lsp = {
					transform_items = function(_, items)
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
						return kept
					end,
				},
				buffer = { min_keyword_length = 3 }, -- buffer words only after 3 chars
			},
		},

		fuzzy = {
			implementation = "prefer_rust_with_warning",
			-- Exact matches first, then fuzzy score, then the language server's own ordering
			sorts = { "exact", "score", "sort_text" },
		},

		cmdline = { enabled = true },
	},
	opts_extend = { "sources.default" },
}
