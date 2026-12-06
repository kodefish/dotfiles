return {
	"stevearc/oil.nvim",
	-- Optional dependencies
	dependencies = { "nvim-tree/nvim-web-devicons" },
	config = function()
		local oil = require("oil")
		oil.setup({
			keymaps = {
				["<C-h>"] = false, -- disable horizontal split
			},
			view_options = {
				-- Never shown, even with hidden files toggled on (g.)
				is_always_hidden = function(name)
					return name == "__pycache__"
				end,
			},
		})
		vim.keymap.set("n", "<leader>-", "<cmd>Oil<cr>", { desc = "Open parent directory" })
	end,
}
