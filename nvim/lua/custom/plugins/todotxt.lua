-- todotxt.nvim: manage a todo.txt file from Neovim.
--
-- Data files live at ~/todos/ (outside the dotfiles repo, since they are data,
-- not config). The same path is used by the todo.txt CLI and the tmux popup so
-- all three entry points operate on one source of truth.
--
-- Provides floating-window todo/done views, an in-process LSP (completion for
-- (priorities), +projects, @contexts; code actions to toggle done, cycle
-- priority, and sort), treesitter syntax highlighting, and ghost-text priority
-- hints. See https://github.com/phrmendes/todotxt.nvim

local todo_dir = vim.env.HOME .. '/todos'

return {
  'phrmendes/todotxt.nvim',
  -- Load when a todotxt buffer opens, the commands are used, or a keymap is hit.
  cmd = { 'TodoTxt', 'DoneTxt' },
  ft = 'todotxt',
  keys = {
    { '<leader>on', '<cmd>TodoTxt new<cr>', desc = 'T[o]do: [n]ew entry' },
    { '<leader>ot', '<cmd>TodoTxt<cr>', desc = 'T[o]do: [t]oggle todo.txt' },
    { '<leader>od', '<cmd>DoneTxt<cr>', desc = 'T[o]do: toggle [d]one.txt' },
    { '<leader>og', '<cmd>TodoTxt ghost<cr>', desc = 'T[o]do: toggle [g]host text' },
  },
  -- config (not opts) because we register the filetype before calling setup.
  config = function()
    -- Map the data files to the `todotxt` filetype so treesitter, the LSP, and
    -- the plugin all activate when they are opened directly (e.g. tmux popup).
    vim.filetype.add {
      filename = {
        ['todo.txt'] = 'todotxt',
        ['done.txt'] = 'todotxt',
      },
    }

    require('todotxt').setup {
      todotxt = todo_dir .. '/todo.txt',
      donetxt = todo_dir .. '/done.txt',
      ghost_text = {
        enable = true,
        mappings = {
          ['(A)'] = 'today',
          ['(B)'] = 'tomorrow',
          ['(C)'] = 'this week',
        },
      },
    }
  end,
}
-- vim: ts=2 sts=2 sw=2 et
