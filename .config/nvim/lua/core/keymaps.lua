local map = vim.keymap.set

-- Set space as my leader key
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Disable the space key
map({ "n", "x" }, "<Space>", "<Nop>", { silent = true })

-- Better split navigation
map("n", "<C-h>", "<C-w>h", { desc = "Go to left window", remap = true })
map("n", "<C-j>", "<C-w>j", { desc = "Go to lower window", remap = true })
map("n", "<C-k>", "<C-w>k", { desc = "Go to upper window", remap = true })
map("n", "<C-l>", "<C-w>l", { desc = "Go to right window", remap = true })

-- Quit neovim
map("n", "<leader>qq", vim.cmd.qa, { desc = "Quit neovim" })

-- Quick write
map("n", "<leader>w", vim.cmd.w, { desc = "Save the current file" })

-- Resize splits with arrow keys
map("n", "<C-Up>", "<cmd>resize +2<CR>", { desc = "Increase window height" })
map("n", "<C-Down>", "<cmd>resize -2<CR>", { desc = "Decrease window height" })
map(
  "n",
  "<C-Left>",
  "<cmd>vertical resize -2<CR>",
  { desc = "Decrease window width" }
)
map(
  "n",
  "<C-Right>",
  "<cmd>vertical resize +2<CR>",
  { desc = "Increase window width" }
)

-- Alt+Left / Alt+Right move a word back / forward, as in the shells
map({ "n", "x" }, "<M-Left>", "b", { desc = "Word back" })
map({ "n", "x" }, "<M-Right>", "w", { desc = "Word forward" })
map({ "i", "c" }, "<M-Left>", "<S-Left>", { desc = "Word back" })
map("c", "<M-Right>", "<S-Right>", { desc = "Word forward" })
-- Stop at the end of the word, like the shells do
map("i", "<M-Right>", "<C-o>e<Right>", { desc = "Word forward" })

-- Better indenting
map("x", "<", "<gv")
map("x", ">", ">gv")

-- https://github.com/mhinz/vim-galore#saner-behavior-of-n-and-n
map(
  "n",
  "n",
  "'Nn'[v:searchforward].'zv'",
  { expr = true, desc = "Next search result" }
)
map(
  { "x", "o" },
  "n",
  "'Nn'[v:searchforward]",
  { expr = true, desc = "Next search result" }
)
map(
  "n",
  "N",
  "'nN'[v:searchforward].'zv'",
  { expr = true, desc = "Previous search result" }
)
map(
  { "x", "o" },
  "N",
  "'nN'[v:searchforward]",
  { expr = true, desc = "Previous search result" }
)

-- Switch to other buffer
map("n", "<leader>bb", "<cmd>e #<CR>", { desc = "Switch to other buffer" })

-- Better up/down
map(
  { "n", "x" },
  "j",
  'v:count == 0 ? "gj" : "j"',
  { desc = "Down", expr = true, silent = true }
)
map(
  { "n", "x" },
  "k",
  'v:count == 0 ? "gk" : "k"',
  { desc = "Up", expr = true, silent = true }
)

-- Add undo breakpoints
map("i", ",", ",<C-g>u")
map("i", ".", ".<C-g>u")
map("i", ";", ";<C-g>u")

-- Do not copy anything with x or c
map({ "n", "x" }, "x", '"_x', { silent = true })
map({ "n", "x" }, "c", '"_c', { silent = true })

-- Only cut with dd when a line it deletes contains something. The lines are
-- counted as dd counts them: a closed fold is one line of the count and is
-- taken whole, and the count stops at the end of the buffer.
---@return string
map("n", "dd", function()
  local fn = vim.fn
  local last = fn.line(".")
  local first = fn.foldclosed(last) == -1 and last or fn.foldclosed(last)
  local bottom = fn.line("$")
  for _ = 2, vim.v.count1 do
    if last >= bottom then
      break
    end
    last = math.max(last, fn.foldclosedend(last)) + 1
  end
  last = math.min(math.max(last, fn.foldclosedend(last)), bottom)
  for _, line in ipairs(vim.api.nvim_buf_get_lines(0, first - 1, last, true)) do
    if line ~= "" then
      return "dd"
    end
  end
  return '"_dd'
end, { expr = true })

-- Add a blank line above current line
map("n", "=", "mzO<Esc>`z", { desc = "Blank line above", silent = true })
map("n", "_", "mzo<Esc>`z", { desc = "Blank line below", silent = true })

-- Terminal mappings
map("t", "<C-h>", "<cmd>wincmd h<CR>", { desc = "Go to left window" })
map("t", "<C-j>", "<cmd>wincmd j<CR>", { desc = "Go to lower window" })
map("t", "<C-k>", "<cmd>wincmd k<CR>", { desc = "Go to upper window" })
map("t", "<C-l>", "<cmd>wincmd l<CR>", { desc = "Go to right window" })

