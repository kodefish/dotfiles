return {
    "nvim-lualine/lualine.nvim",
    opts = {
        options = {
            theme = "auto"
        },
        sections = {
            lualine_x = { "whichpy", "encoding", "fileformat", "filetype" },
        },
    }
}
