-- ─────────────────────────────────────────────────────────────────────────────
-- Ktec: Document & Media Reader Plugin Spec (PDF, DOCX, Images, Videos, MD)
-- ─────────────────────────────────────────────────────────────────────────────

return {
    name = "ktec-reader",
    dir = vim.fn.stdpath("config"),
    lazy = false,
    priority = 40,
    dependencies = {
        "MeanderingProgrammer/render-markdown.nvim",
    },
    cmd = { "DocReader", "DocOpenExternal", "ImageViewer", "VideoViewer" },
    keys = {
        { "<leader>vr", "<cmd>DocReader<CR>", desc = "Document reader: open file" },
        { "<leader>vi", "<cmd>ImageViewer<CR>", desc = "Image viewer: inspect image" },
        { "<leader>vm", "<cmd>VideoViewer<CR>", desc = "Media inspector: inspect video" },
        { "<leader>vo", "<cmd>DocOpenExternal<CR>", desc = "Media reader: open external" },
    },
    config = function()
        require("Ktec.reader").setup()
    end,
}
