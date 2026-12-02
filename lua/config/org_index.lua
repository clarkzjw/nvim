local M = {}

local BEGIN = '# BEGIN AUTO-INDEX'
local END = '# END AUTO-INDEX'
local cache = {}
local timer

local function metadata(path)
  local stat = vim.uv.fs_stat(path)
  if not stat then
    return { path = path }
  end
  local stamp = table.concat({ stat.mtime.sec, stat.mtime.nsec, stat.size }, ':')
  if cache[path] and cache[path].stamp == stamp then
    return cache[path]
  end
  local info = { path = path, stamp = stamp, empty = stat.size == 0 }
  for _, line in ipairs(vim.fn.readfile(path, '', 100)) do
    if line:match('^%*+%s') then
      break
    end
    info.title = info.title or line:match('^#%+[Tt][Ii][Tt][Ll][Ee]:%s*(.-)%s*$')
    info.id = info.id or line:match('^%s*:ID:%s*(%S+)')
  end
  cache[path] = info
  return info
end

local function label(info)
  return info.title or vim.fn.fnamemodify(info.path, ':t:r')
end

local function link(info, relative)
  return '- ' .. require('org.links').format(info.id and ('id:' .. info.id) or ('file:' .. relative), label(info))
end

local function scan(path, parent, db)
  local dir = { path = path, parent = parent, children = {}, notes = {} }
  dir.index = metadata(path .. '/index.org')
  if not dir.index.stamp or dir.index.empty then
    dir.index.title = parent and vim.fs.basename(path) or 'Knowledge Base'
    dir.index.id = require('org.id').new_id()
  end
  for name, kind in vim.fs.dir(path) do
    local full = path .. '/' .. name
    if kind == 'directory' and db.is_roam_file(full .. '/index.org') then
      dir.children[#dir.children + 1] = scan(full, dir, db)
    elseif kind == 'file' and name ~= 'index.org' and db.is_roam_file(full) then
      dir.notes[#dir.notes + 1] = metadata(full)
    end
  end
  local function by_title(a, b)
    local left, right = label(a):lower(), label(b):lower()
    return left == right and a.path < b.path or left < right
  end
  table.sort(dir.children, function(a, b) return by_title(a.index, b.index) end)
  table.sort(dir.notes, by_title)
  return dir
end

local function section(dir)
  local lines = { BEGIN, '* Subtopics' }
  for _, child in ipairs(dir.children) do
    lines[#lines + 1] = link(child.index, vim.fs.basename(child.path) .. '/index.org')
  end
  lines[#lines + 1] = ''
  lines[#lines + 1] = '* Notes'
  for _, note in ipairs(dir.notes) do
    lines[#lines + 1] = link(note, vim.fs.basename(note.path))
  end
  if dir.parent then
    lines[#lines + 1] = ''
    lines[#lines + 1] = '* Navigation'
    lines[#lines + 1] = '- ' .. require('org.links').format('file:../index.org', 'Up: ' .. label(dir.parent.index))
  end
  lines[#lines + 1] = END
  return lines
end

local function write_index(dir)
  local path = dir.index.path
  local buf = require('org.utils').find_buffer(path)
  -- Retry on the next refresh instead of overwriting an unsaved index buffer.
  if buf and vim.bo[buf].modified then
    return 0
  end
  local original = vim.fn.filereadable(path) == 1 and vim.fn.readfile(path) or {}
  local first, last
  for row, line in ipairs(original) do
    if line == BEGIN then
      assert(not first, 'Duplicate auto-index markers in ' .. path)
      first = row
    elseif line == END then
      assert(not last, 'Duplicate auto-index markers in ' .. path)
      last = row
    end
  end
  assert((not first and not last) or (first and last and first < last),
    'Incomplete auto-index markers in ' .. path)

  local lines
  if first then
    lines = vim.list_slice(original, 1, first - 1)
  elseif #original > 0 then
    lines = vim.deepcopy(original)
  else
    lines = {
      ':PROPERTIES:', ':ID: ' .. dir.index.id, ':END:',
      '#+TITLE: ' .. dir.index.title, '#+FILETAGS: :topic:index:',
    }
  end
  if not first and lines[#lines] ~= '' then
    lines[#lines + 1] = ''
  end
  vim.list_extend(lines, section(dir))
  if last then
    vim.list_extend(lines, vim.list_slice(original, last + 1))
  end
  if vim.deep_equal(original, lines) then
    return 0
  end
  assert(vim.fn.writefile(lines, path) == 0, 'Could not write ' .. path)
  cache[path] = nil
  if buf then
    vim.api.nvim_buf_call(buf, function() vim.cmd('checktime ' .. buf) end)
  end
  return 1
end

function M.refresh()
  local db = require('org.extensions.roam.db')
  local root = db.directory()
  if vim.fn.isdirectory(root) ~= 1 then
    -- The knowledge base may have been deleted intentionally for a fresh start.
    -- Recreate its home instead of leaving the updater permanently idle.
    vim.fn.mkdir(root, 'p')
    cache = {}
  end
  local changed, present = 0, {}
  local function update(dir)
    present[dir.index.path] = true
    for _, note in ipairs(dir.notes) do present[note.path] = true end
    for _, child in ipairs(dir.children) do update(child) end
    changed = changed + write_index(dir)
  end
  update(scan(root, nil, db))
  for path in pairs(cache) do
    if not present[path] then cache[path] = nil end
  end
  -- Also refresh ID locations after renames, even if the ID links stay identical.
  db.sync()
  return changed
end

function M.stop()
  if timer then
    timer:stop()
    timer:close()
    timer = nil
  end
end

function M.setup()
  M.stop()
  local last_error
  local function refresh()
    local ok, err = pcall(M.refresh)
    if not ok and err ~= last_error then
      vim.notify('Org directory index: ' .. tostring(err), vim.log.levels.WARN)
    end
    last_error = not ok and err or nil
  end
  local group = vim.api.nvim_create_augroup('OrgDirectoryIndex', { clear = true })
  vim.api.nvim_create_autocmd('BufWritePost', {
    group = group, pattern = '*.org', callback = function() vim.schedule(refresh) end,
  })
  vim.api.nvim_create_autocmd('FocusGained', { group = group, callback = refresh })
  vim.api.nvim_create_autocmd('VimLeavePre', { group = group, callback = M.stop })
  vim.api.nvim_create_user_command('OrgIndexRefresh', refresh, {
    force = true, desc = 'Refresh knowledge-base directory indexes',
  })
  vim.keymap.set('n', '<leader>omh', function()
    refresh()
    vim.cmd.edit(require('org.extensions.roam.db').directory() .. '/index.org')
  end, { desc = 'Open knowledge-base home index' })
  -- Polling also catches changes made by Dropbox or other programs, including
  -- nested directory changes, on both macOS and Linux.
  timer = assert(vim.uv.new_timer())
  timer:start(2000, 2000, vim.schedule_wrap(refresh))
  refresh()
end

return M
