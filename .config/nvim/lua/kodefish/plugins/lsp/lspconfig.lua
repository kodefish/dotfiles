return {
	{
		"neolooong/whichpy.nvim",
		dependencies = {
			"mfussenegger/nvim-dap-python", -- optional: DAP support
		},
		opts = {},
		keys = {
			{ "<leader>vp", "<cmd>WhichPy select<cr>", desc = "Select Python interpreter" },
		},
	},
	{
		"neovim/nvim-lspconfig",
		lazy = false,
		dependencies = {
			"saghen/blink.cmp", -- completion capabilities to advertise to servers
			"folke/neoconf.nvim", -- Per-project lsp config
			"seblyng/roslyn.nvim", -- Advanced dotnet configuration
		},
		config = function()
			-- Nvim 0.12 ships `:lsp`, so nvim-lspconfig no longer defines `:LspRestart`.
			-- Shim it for plugins (whichpy.nvim) and keymaps below that still call it.
			if vim.fn.exists(":LspRestart") == 0 then
				vim.api.nvim_create_user_command("LspRestart", function(info)
					vim.cmd("lsp restart " .. info.args)
				end, { nargs = "*", desc = "Restart LSP clients (alias for :lsp restart)" })
			end

			-- IMPORTANT: make sure to setup neoconf before lspconfig
			local neoconf = require("neoconf")
			neoconf.setup()

			-- Lsp config
			local blink = require("blink.cmp")

			-- set general keymaps
			local opts = { noremap = true, silent = true }

			opts.desc = "Show line diagnostics"
			vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, opts)

			opts.desc = "Show buffer diagnostics"
			vim.keymap.set("n", "<leader>E", "<cmd>Telescope diagnostics bufnr=0<cr>", opts)

			opts.desc = "Go to previous diagnostic"
			vim.keymap.set("n", "[d", function()
				vim.diagnostic.jump({ count = -1 })
			end, opts)

			opts.desc = "Go to next diagnostic"
			vim.keymap.set("n", "]d", function()
				vim.diagnostic.jump({ count = 1 })
			end, opts)

			-- Organize imports with ruff (if attached), then format. Synchronous, so the
			-- formatter sees the sorted imports.
			local function format_buffer()
				local bufnr = vim.api.nvim_get_current_buf()
				for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr, name = "ruff" })) do
					local params = vim.lsp.util.make_range_params(0, client.offset_encoding)
					params.context = { only = { "source.organizeImports" }, diagnostics = {} }
					local response = client:request_sync("textDocument/codeAction", params, 2000, bufnr)
					for _, action in ipairs(response and response.result or {}) do
						if not action.edit and client:supports_method("codeAction/resolve") then
							local resolved = client:request_sync("codeAction/resolve", action, 2000, bufnr)
							action = resolved and resolved.result or action
						end
						if action.edit then
							vim.lsp.util.apply_workspace_edit(action.edit, client.offset_encoding)
						end
					end
				end
				vim.lsp.buf.format({ bufnr = bufnr })
			end

			-- Code actions grouped by server: ty first (imports, type fixes), then the
			-- others, ruff's lint actions last. Neovim lists them in no set server order.
			local action_rank = { ty = 1, ruff = 3 }
			local function code_action()
				local select = vim.ui.select
				-- Reorder the list on its way to the picker, then put the picker back
				vim.ui.select = function(items, opts, on_choice)
					vim.ui.select = select
					if opts and opts.kind == "codeaction" then
						local function rank(i)
							local client = vim.lsp.get_client_by_id(items[i].ctx.client_id)
							return action_rank[client and client.name] or 2
						end
						local order = {}
						for i = 1, #items do
							order[i] = { item = items[i], rank = rank(i), index = i }
						end
						-- Within a server, keep the server's own order
						table.sort(order, function(a, b)
							if a.rank ~= b.rank then
								return a.rank < b.rank
							end
							return a.index < b.index
						end)
						items = vim.tbl_map(function(o)
							return o.item
						end, order)
					end
					return select(items, opts, on_choice)
				end
				vim.lsp.buf.code_action()
			end

			local on_attach = function(client, bufnr)
				-- Set buffer specific keymaps
				local bufopts = { noremap = true, silent = false, buffer = bufnr }

				bufopts.desc = "Go to definition"
				vim.keymap.set("n", "gd", vim.lsp.buf.definition, bufopts)

				bufopts.desc = "Get references"
				vim.keymap.set("n", "gr", vim.lsp.buf.references, bufopts)

				bufopts.desc = "Show documentation for object under the cursor"
				vim.keymap.set("n", "K", vim.lsp.buf.hover, bufopts)

				-- bufopts.desc = "List all symbols in the current workspace"
				-- vim.keymap.set("n", "<leader>vws", vim.lsp.buf.workspace_symbol, bufopts)

				bufopts.desc = "Open diagnostics float"
				vim.keymap.set("n", "<leader>vd", vim.diagnostic.open_float, bufopts)

				bufopts.desc = "Show code actions"
				vim.keymap.set({ "n", "v" }, "<leader>ca", code_action, bufopts)

				bufopts.desc = "Show LSP references"
				vim.keymap.set("n", "<leader>fr", "<cmd>Telescope lsp_references<cr>", bufopts)

				bufopts.desc = "Smart rename"
				vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, bufopts)

				bufopts.desc = "Organize imports and format file"
				vim.keymap.set("n", "<leader>vff", format_buffer, bufopts)

				bufopts.desc = "Show signature help"
				vim.keymap.set("n", "<leader>sh", vim.lsp.buf.signature_help, bufopts)

				bufopts.desc = "Restart LSP"
				vim.keymap.set("n", "<leader>lr", "<cmd>LspRestart<cr>", bufopts)

				-- <C-Space> (show completions) comes from blink.cmp; see plugins/completions.lua
				if client.name == "ruff" then
					-- Disable hover in favor of basedpyright / ty
					client.server_capabilities.hoverProvider = false
				end
			end

			local capabilities = blink.get_lsp_capabilities()

			-- Lua
			vim.lsp.enable("lua_ls")
			vim.lsp.config("lua_ls", {
				cmd = { "lua-language-server" },
				filetypes = { "lua" },
				root_markers = {
					".luarc.json",
					".luarc.jsonc",
					".luacheckrc",
					".stylua.toml",
					"stylua.toml",
					"selene.toml",
					"selene.yml",
					".git",
				},
				capabilities = capabilities,
				on_attach = on_attach,
				settings = {
					Lua = {
						diagnostics = {
							globals = { "vim" },
							missing_parameters = false, -- disable missing parameters for lua
						},
						completion = {
							callSnippet = "Replace",
						},
					},
				},
			})

			-- Python: basedpyright or ty, chosen per project (see kodefish.core.python.type_checker)
			local python = require("kodefish.core.python")
			local function python_root_dir(checker)
				return function(bufnr, on_dir)
					local name, root = python.type_checker(bufnr)
					if name == checker then
						on_dir(root)
					end
				end
			end

			vim.lsp.enable("basedpyright")
			vim.lsp.config("basedpyright", {
				cmd = { "basedpyright-langserver", "--stdio" },
				filetypes = { "python" },
				root_dir = python_root_dir("basedpyright"),
				capabilities = capabilities,
				on_attach = on_attach,
				-- basedpyright doesn't discover pixi envs on its own; whichpy (<leader>vp) can override this
				before_init = function(_, config)
					config.settings.python.pythonPath = python.get_python_path(config.root_dir)
					-- match CI's pyright in projects with their own pyright config
					config.settings.basedpyright.analysis.configFilePath =
						python.basedpyright_standard_config(config.root_dir)
				end,
				settings = {
					python = {},
					basedpyright = {
						analysis = {
							autoSearchPaths = true,
							diagnosticMode = "openFilesOnly",
							-- for projects without a pyright config; see basedpyright_standard_config for the rest
							typeCheckingMode = "standard",
							useLibraryCodeForTypes = true,
						},
					},
				},
			})

			vim.lsp.enable("ty")
			vim.lsp.config("ty", {
				cmd = { "ty", "server" },
				filetypes = { "python" },
				root_dir = python_root_dir("ty"),
				capabilities = capabilities,
				on_attach = on_attach,
				settings = {
					ty = {
						-- ty auto-detects .venv / VIRTUAL_ENV; project config lives in ty.toml or [tool.ty]
						-- 	for pixi: configuration = { environment = { python = ".pixi/envs/default" } },
						diagnosticMode = "openFilesOnly",
					},
				},
			})

			vim.lsp.enable("ruff")
			vim.lsp.config("ruff", {
				cmd = { "ruff", "server", "--preview" },
				filetypes = { "python" },
				-- Don't lint installed packages (e.g. after go-to-definition): wheels that force-include
				-- pyproject.toml put it at site-packages root, with `extend` paths that don't resolve there.
				root_dir = function(bufnr, on_dir)
					local fname = vim.api.nvim_buf_get_name(bufnr)
					if fname:find("/site%-packages/") then
						return
					end
					on_dir(vim.fs.root(bufnr, { "pyproject.toml", "ruff.toml", ".ruff.toml", ".git" }))
				end,
				capabilities = capabilities,
				on_attach = on_attach,
				settings = {
					configurationPreference = "filesystemFirst", -- workspace config takes precedence
					fixAll = false, -- disable source.fixAll action
					lint = {
						extendSelect = {
							"I", -- Import sorting (isort)
							"F", -- Pyflakes (basic linting and static analysis)
							"E", -- Error checking (generally part of pyflakes and pylint)
							"C", -- Cyclomatic complexity and other code complexity checks
							"R", -- Refactor and code quality checks
						},
					},
				},
			})

			-- YAML
			local yamlls_capabilities = blink.get_lsp_capabilities()
			yamlls_capabilities.textDocument.foldingRange = {
				dynamicRegistration = false,
				lineFoldingOnly = true,
			}

			vim.lsp.enable("yamlls")
			vim.lsp.config("yamlls", {
				cmd = { "yaml-language-server", "--stdio" },
				filetypes = { "yaml", "yaml.docker-compose" },
				root_markers = { ".git" },
				capabilities = yamlls_capabilities,
				on_attach = function(client, bufnr)
					-- Don't attach to .jinja template files (they contain Jinja syntax)
					local filename = vim.api.nvim_buf_get_name(bufnr)
					if filename:match("%.jinja2?$") then
						-- Detach immediately to prevent LSP errors
						vim.schedule(function()
							vim.lsp.buf_detach_client(bufnr, client.id)
						end)
						return
					end
					-- Attach normally for regular YAML files
					on_attach(client, bufnr)
				end,
				settings = {
					yaml = {
						format = {
							enable = true,
						},
						schemas = {
							["https://json.schemastore.org/github-workflow.json"] = "/.github/workflows/*",
						},
					},
				},
			})

			-- C# via roslyn.nvim
			local roslyn = require("roslyn")
			roslyn.setup({
				-- plugin-level options (solution discovery, etc.)
				broad_search = true, -- search parent dirs for .sln/.csproj in mono-repos
				lock_target = false, -- allow changing solution/project with :Roslyn target
				silent = false, -- show notifications on events
				ft = { "cs" }, -- only attach to C# files
			})

			vim.lsp.enable("roslyn")
			vim.lsp.config("roslyn", {
				cmd = {
					vim.fn.stdpath("data") .. "/mason/bin" .. "/roslyn",
					"--stdio",
					"--logLevel=Information",
					"--extensionLogDirectory=" .. vim.fs.dirname(vim.lsp.log.get_filename()),
				},
				filetypes = { "cs" },
				on_attach = on_attach,
				capabilities = capabilities,
				settings = {
					["csharp|navigation"] = {
						dotnet_enable_decompilation_support = true,
					},
					["csharp|code_lens"] = {
						dotnet_enable_references_code_lens = true,
					},
					["csharp|inlay_hints"] = {
						csharp_enable_inlay_hints_for_implicit_object_creation = true,
						csharp_enable_inlay_hints_for_implicit_variable_types = true,
						csharp_enable_inlay_hints_for_lambda_parameter_types = true,
						csharp_enable_inlay_hints_for_types = true,
						dotnet_enable_inlay_hints_for_indexer_parameters = true,
						dotnet_enable_inlay_hints_for_literal_parameters = true,
						dotnet_enable_inlay_hints_for_object_creation_parameters = true,
						dotnet_enable_inlay_hints_for_other_parameters = true,
						dotnet_enable_inlay_hints_for_parameters = true,
						dotnet_suppress_inlay_hints_for_parameters_that_differ_only_by_suffix = true,
						dotnet_suppress_inlay_hints_for_parameters_that_match_argument_name = true,
						dotnet_suppress_inlay_hints_for_parameters_that_match_method_intent = true,
					},
				},
			})

			-- Terraform-specific on_attach with helper commands
			local terraform_on_attach = function(client, bufnr)
				on_attach(client, bufnr)
				local bufopts = { noremap = true, silent = true, buffer = bufnr }

				bufopts.desc = "Terraform init and reload LSP"
				vim.keymap.set("n", "<leader>ti", function()
					local dir = vim.fn.expand("%:p:h")
					vim.notify("Running terraform init in " .. dir)
					vim.fn.jobstart({ "terraform", "init" }, {
						cwd = dir,
						on_exit = function(_, exit_code)
							if exit_code == 0 then
								vim.notify("terraform init completed, restarting LSP...")
								vim.cmd("LspRestart")
							else
								vim.notify("terraform init failed with exit code " .. exit_code, vim.log.levels.ERROR)
							end
						end,
					})
				end, bufopts)
			end

			-- Terraform
			vim.lsp.enable("terraformls")
			vim.lsp.config("terraformls", {
				cmd = { "terraform-ls", "serve" },
				filetypes = { "terraform", "terraform-vars" },
				root_markers = { ".terraform", ".git", "*.tf" },
				capabilities = capabilities,
				on_attach = terraform_on_attach,
				settings = {
					terraform = {
						validateOnSave = true,
					},
					["terraform-ls"] = {
						indexing = {
							enabled = true,
							ignorePaths = {},
							ignoreDirectoryNames = { ".git", ".terraform", "node_modules" },
						},
					},
				},
			})
		end,
	},
}
