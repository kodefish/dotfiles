return {
	"catppuccin/nvim",
	lazy = false,
	name = "catppuccin",
	priority = 1000,
	dependencies = {
		-- Reports macOS light/dark switches as they happen; the build step installs its CLI
		{
			"cormacrelf/dark-notify",
			cond = vim.fn.has("mac") == 1,
			build = "brew install cormacrelf/tap/dark-notify",
		},
	},
	config = function()
		-- Latte when 'background' is light, Frappé when dark
		require("catppuccin").setup({
			background = { light = "latte", dark = "frappe" },
			custom_highlights = function(colors)
				return {
					-- Completion items in the normal text colour rather than faded grey,
					-- with the typed characters in bold blue
					BlinkCmpMenu = { fg = colors.text, bg = colors.mantle },
					BlinkCmpLabelMatch = { fg = colors.blue, style = { "bold" } },
				}
			end,
		})

		-- Rex doesn't answer the background colour query (OSC 11) that nvim uses
		-- to set 'background', so follow the macOS appearance, which Rex follows too
		if vim.fn.has("mac") == 1 then
			local cmd = { "defaults", "read", "-g", "AppleInterfaceStyle" }
			local function apply(out)
				local bg = (out.stdout or ""):match("Dark") and "dark" or "light"
				if vim.o.background ~= bg then
					vim.o.background = bg
				end
			end

			-- Once before the colorscheme loads, so startup doesn't flash the wrong theme
			apply(vim.system(cmd, { text = true }):wait())

			if vim.fn.executable("dark-notify") == 1 then
				require("dark_notify").run()
			else
				-- No CLI (brew missing or build failed): poll instead
				local timer = assert(vim.uv.new_timer())
				timer:start(3000, 3000, function()
					vim.system(cmd, { text = true }, vim.schedule_wrap(apply))
				end)
			end
		end

		vim.cmd.colorscheme("catppuccin")
	end,
}
