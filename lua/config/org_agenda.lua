local M = {}

function M.setup()
  local view = require('org.agenda.view')
  local open = view.open

  -- Org's built-in "split" mode runs :only. Make our own bottom split,
  -- then let "current" mode populate it without closing the other windows.
  view.open = function(agenda, opts)
    if require('org.config').opts.agenda.window ~= 'current' then
      return open(agenda, opts)
    end
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == 'orgagenda' then
        return open(agenda, opts)
      end
    end

    local previous = vim.api.nvim_get_current_win()
    vim.cmd('botright split')
    local split = vim.api.nvim_get_current_win()
    local ok, err = pcall(open, agenda, opts)
    if not ok then
      if vim.api.nvim_win_is_valid(split) then
        vim.api.nvim_win_close(split, true)
      end
      if vim.api.nvim_win_is_valid(previous) then
        vim.api.nvim_set_current_win(previous)
      end
      error(err, 0)
    end

    -- Keep Org's normal resize and quit behavior for a split agenda.
    view.state.win_mode = 'split'
    view.state.prev_win = previous
    view.fit_window()
  end
end

return M
