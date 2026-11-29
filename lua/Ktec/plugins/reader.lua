-- ─────────────────────────────────────────────────────────────────────────────
-- Ktec: Document Reader Plugin Spec (PDF, DOCX, Markdown)
-- ─────────────────────────────────────────────────────────────────────────────

return {
    name = "ktec-reader",
    dir = vim.fn.stdpath("config"),
    lazy = false,
    priority = 40,
    dependencies = {
        "MeanderingProgrammer/render-markdown.nvim",
    },
    cmd = { "DocReader", "DocOpenExternal" },
    keys = {
        { "<leader>vr", "<cmd>DocReader<CR>", desc = "Document reader: open file" },
        { "<leader>vo", "<cmd>DocOpenExternal<CR>", desc = "Document reader: open external" },
    },
    config = function()
        require("Ktec.reader").setup()
    end,
}
