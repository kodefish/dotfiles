return {
	"nvim-telescope/telescope.nvim",
	tag = "0.1.5",
	dependencies = {
		"nvim-lua/plenary.nvim",
		-- { "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
		"nvim-treesitter/nvim-treesitter",
		"nvim-telescope/telescope-ui-select.nvim",
	},
	config = function()
		local ok, ts_parsers = pcall(require, "nvim-treesitter.parsers")
		if ok and ts_parsers.ft_to_lang == nil then
			ts_parsers.ft_to_lang = vim.treesitter.language.get_lang
		end
		if ok and ts_parsers.get_parser == nil then
			ts_parsers.get_parser = vim.treesitter.get_parser
		end

		if package.preload["nvim-treesitter.configs"] == nil then
			package.preload["nvim-treesitter.configs"] = function()
				return {
					is_enabled = function(module, lang, bufnr)
						if module ~= "highlight" then
							return true
						end

						local filename = vim.api.nvim_buf_get_name(bufnr)
						return not (lang == "yaml" and (filename:match("%.jinja$") or filename:match("%.jinja2$")))
					end,
					get_module = function(module)
						if module == "highlight" then
							return { additional_vim_regex_highlighting = false }
						end
						return {}
					end,
				}
			end
		end

		local telescope = require("telescope")
		local actions = require("telescope.actions")
		local builtin = require("telescope.builtin")

		telescope.setup({
			defaults = {
				path_display = { "truncate" },
				preview = {
					treesitter = false,
				},
				mappings = {
					i = {
						["<C-k>"] = actions.move_selection_previous, -- move to previous result
						["<C-j>"] = actions.move_selection_next, -- move to next result
						["<C-l>"] = actions.send_to_qflist + actions.open_qflist, -- send items to quickfix list
					},
				},
			},
			pickers = {
				find_files = {
					hidden = true, -- include .github, .env, etc.
				},
				live_grep = {
					additional_args = function()
						return {
							"--hidden", -- search hidden files/dirs
							"--glob",
							"!.git/", -- but still ignore .git
						}
					end,
				},
			},
			extensions = {
				["ui-select"] = {
					require("telescope.themes").get_dropdown({}),
				},
			},
		})

		-- Use fzf to fuzzy find
		-- telescope.load_extension("fzf")
		telescope.load_extension("ui-select")

		-- Small wrapper around git_files to fallback on find_files when not in git repo
		local function is_git_repo()
			local handle = io.popen("git rev-parse --is-inside-work-tree 2>/dev/null")
			local result = handle:read("*a")
			handle:close()
			return result:match("true")
		end

		local function project_files()
			if is_git_repo() then
				builtin.git_files()
			else
				builtin.find_files()
			end
		end

		-- Keymaps
		vim.keymap.set("n", "<leader>ff", project_files, { desc = "Fuzzy find files in project (git or cwd)" })
		vim.keymap.set("n", "<leader>fs", builtin.live_grep, { desc = "Fuzzy find string in files in cwd" })
		vim.keymap.set("n", "<leader>fb", builtin.buffers, { desc = "Show open buffers" })
		vim.keymap.set({ "n", "v" }, "<leader>fc", builtin.grep_string, { desc = "Search string under cursor in cwd" })
	end,
}
