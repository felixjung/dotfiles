return {
  {
    "carderne/pi-nvim",
    opts = { set_default_keymaps = false },
    config = function(_, opts)
      require("pi-nvim").setup(opts)
      require("pi-nvim.ui").open = require("config.pi-ui").open
    end,
    cmd = {
      "Pi",
      "PiSend",
      "PiSendFile",
      "PiSendSelection",
      "PiSendBuffer",
      "PiPing",
      "PiSessions",
    },
    keys = {
      { "<leader>ai", "<cmd>Pi<cr>", desc = "Send to Pi" },
      { "<leader>ai", ":Pi<cr>", mode = "x", desc = "Send selection to Pi" },
      { "<leader>aI", "<cmd>PiSessions<cr>", desc = "Select Pi session" },
    },
  },
  {
    "zbirenbaum/copilot.lua",
    optional = true,
    opts = { filetypes = { ["pi-nvim-prompt"] = false } },
  },
}
