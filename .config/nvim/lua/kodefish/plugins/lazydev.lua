-- Neovim's Lua API and installed plugins for lua_ls, only in Lua files that use them
return {
	"folke/lazydev.nvim",
	ft = "lua",
	opts = {
		library = {
			-- Load luvit types when `vim.uv` is used
			{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
		},
	},
}
