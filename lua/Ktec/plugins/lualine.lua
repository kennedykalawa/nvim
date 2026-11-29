return {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
        local lualine     = require("lualine")
        local lazy_status = require("lazy.status")

        local colors = {
            color0 = "#092236",
            color1 = "#ff5874",
            color2 = "#c3ccdc",
            color3 = "#1c1e26",
            color6 = "#a1aab8",
            color7 = "#828697",
            color8 = "#ae81ff",
        }

        local my_theme = {
            replace  = { a = { fg = colors.color0, bg = colors.color1, gui = "bold" }, b = { fg = colors.color2, bg = colors.color3 } },
            inactive = { a = { fg = colors.color6, bg = colors.color3, gui = "bold" }, b = { fg = colors.color6, bg = colors.color3 }, c = { fg = colors.color6, bg = colors.color3 } },
            normal   = { a = { fg = colors.color0, bg = colors.color7, gui = "bold" }, b = { fg = colors.color2, bg = colors.color3 }, c = { fg = colors.color2, bg = colors.color3 } },
            visual   = { a = { fg = colors.color0, bg = colors.color8, gui = "bold" }, b = { fg = colors.color2, bg = colors.color3 } },
            insert   = { a = { fg = colors.color0, bg = colors.color2, gui = "bold" }, b = { fg = colors.color2, bg = colors.color3 } },
        }

        local mode = {
            "mode",
            fmt = function(str) return " " .. str end,
        }

        local diff = {
            "diff",
            colored = true,
            symbols = { added = " ", modified = " ", removed = " " },
        }

        local filename = { "filename", file_status = true, path = 0 }
        local branch   = { "branch", icon = { "", color = { fg = "#A6D4DE" } }, "|" }

        lualine.setup({
            icons_enabled = true,
            options = {
                theme = my_theme,
                component_separators = { left = "|", right = "|" },
                section_separators   = { left = "|", right = "" },
            },
            sections = {
                lualine_a = { mode },
                lualine_b = { branch },
                lualine_c = {
                    diff,
                    filename,
                    {
                        function()
                            return require("nvim-navic").get_location()
                        end,
                        cond = function()
                            return package.loaded["nvim-navic"] and require("nvim-navic").is_available()
                        end,
                        color = { fg = "#7aa2f7" },
                    },
                },
                lualine_x = {
                    {
                        "diagnostics",
                        sources = { "nvim_diagnostic" },
                        symbols = { error = " ", warn = " ", info = " ", hint = "󰠠 " },
                        colored = true,
                    },
                    {
                        lazy_status.updates,
                        cond  = lazy_status.has_updates,
                        color = { fg = "#ff9e64" },
                    },
                    { "filetype" },
                    { "macro", fmt = function() local reg = vim.fn.reg_recording() return reg ~= "" and "@"..reg or "" end },
                    { "searchcount" },
                },
                lualine_y = { "progress" },
                lualine_z = { "location" },
            },
        })
    end,
}
