local M = {}

-- org.nvim currently hardcodes Monday-first calendars. Override the grid and
-- its mouse hit testing together, retaining the upstream title, footer and keys.
function M.setup()
  local calendar = require('org.calendar')
  local date = require('org.date')
  local render = calendar.render
  local margin, week, cell = 1, 4, 4

  local function grid_start(sel)
    local first = date.days_from_civil(sel.year, sel.month, 1)
    return first - date.from_days(first):weekday() % 7
  end

  calendar.render = function(sel, opts)
    opts = opts or {}
    local lines, original_marks = render(sel, opts)
    local marks = {}
    for _, mark in ipairs(original_marks) do
      if mark[1] < 3 or mark[1] > 9 then
        marks[#marks + 1] = mark
      end
    end
    local function mark(row, start_col, end_col, group, priority)
      marks[#marks + 1] = { row, start_col, end_col, group, priority or 100 }
    end

    local header = '  Wk '
    mark(3, margin, margin + week, 'OrgCalendarWeekNumber')
    for i, name in ipairs({ 'Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa' }) do
      local col = #header + 1
      header = header .. ' ' .. name .. ' '
      mark(3, col, col + 2,
        (i == 1 or i == 7) and 'OrgCalendarWeekendHeader' or 'OrgCalendarWeekday')
    end
    lines[4] = header

    local start = grid_start(sel)
    local today = (opts.today or date.today()):days()
    for row = 4, 9 do
      local sunday = start + (row - 4) * 7
      -- ISO week numbers refer to the Monday in this Sunday-first row.
      local thursday = sunday + 4
      local year = date.from_days(thursday).year
      local number = math.floor((thursday - date.days_from_civil(year, 1, 1)) / 7) + 1
      local line = string.format('  %2d ', number)
      mark(row, margin, margin + week, 'OrgCalendarWeekNumber')
      for i = 0, 6 do
        local days = sunday + i
        local d = date.from_days(days)
        local col = #line
        line = line .. string.format(' %2d ', d.day)
        local group = d.month ~= sel.month and 'OrgCalendarOutside'
          or ((i == 0 or i == 6) and 'OrgCalendarWeekend' or 'OrgCalendarDay')
        mark(row, col + 1, col + 3, group)
        if opts.marks and opts.marks[days] then
          mark(row, col + 1, col + 3, opts.marks[days], 120)
        end
        if days == today then
          mark(row, col + 1, col + 3, 'OrgCalendarToday', 150)
        end
        if days == sel:days() then
          mark(row, col, col + cell, 'OrgCalendarSelected', 200)
        end
      end
      lines[row + 1] = line
    end
    return lines, marks
  end

  calendar.date_at = function(sel, row, col)
    local w, x = row - 4, col - margin - week
    if w < 0 or w > 5 or x < 0 or x >= 7 * cell then
      return nil
    end
    local d = date.from_days(grid_start(sel) + w * 7 + math.floor(x / cell))
    return sel:clone({ year = d.year, month = d.month, day = d.day })
  end
end

return M
