return {
  { -- Highlight, edit, and navigate code
    'nvim-treesitter/nvim-treesitter',
    branch = 'main',
    lazy = false, -- main branch does not support lazy-loading
    build = ':TSUpdate',
    config = function()
      local ts = require 'nvim-treesitter'

      -- Replaces ensure_installed (async; no-op if already installed)
      ts.install { 'bash', 'c', 'diff', 'html', 'lua', 'luadoc', 'markdown', 'markdown_inline', 'query', 'todotxt', 'vim', 'vimdoc' }

      -- Languages that keep vim regex highlighting and skip treesitter indent
      -- (replaces additional_vim_regex_highlighting / indent.disable)
      local regex_langs = { ruby = true }

      ---@param buf integer
      ---@param lang string
      local function attach(buf, lang)
        if not vim.treesitter.language.add(lang) then
          return
        end
        vim.treesitter.start(buf, lang) -- replaces highlight.enable
        if regex_langs[lang] then
          vim.bo[buf].syntax = 'on'
        elseif vim.treesitter.query.get(lang, 'indents') then
          vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()" -- replaces indent.enable
        end
      end

      local available = ts.get_available()

      vim.api.nvim_create_autocmd('FileType', {
        group = vim.api.nvim_create_augroup('custom-treesitter', { clear = true }),
        callback = function(args)
          local lang = vim.treesitter.language.get_lang(args.match)
          if not lang then
            return
          end
          if vim.tbl_contains(ts.get_installed 'parsers', lang) then
            attach(args.buf, lang)
          elseif vim.tbl_contains(available, lang) then
            -- replaces auto_install = true
            ts.install(lang):await(function()
              attach(args.buf, lang)
            end)
          else
            attach(args.buf, lang) -- e.g. parsers bundled with Neovim
          end
        end,
      })
    end,
    -- Optional extras (need their own `main` branches):
    --    - https://github.com/nvim-treesitter/nvim-treesitter-context
    --    - https://github.com/nvim-treesitter/nvim-treesitter-textobjects
    -- Incremental selection is now built into Neovim 0.12: `:help treesitter-incremental-selection`
  },
}
-- vim: ts=2 sts=2 sw=2 et
