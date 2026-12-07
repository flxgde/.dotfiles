vim.flxg = { }

function vim.flxg.ngjump()
  local filepath = vim.fn.expand("%:p")
  local ext = vim.fn.expand("%:e")
  local basename = filepath:sub(1, #filepath - #ext - 1)

  if ext == "html" then
    vim.cmd("edit " .. basename .. ".ts")
  elseif ext == "ts" then
    local html_file = basename .. ".html"
    if vim.fn.filereadable(html_file) == 1 then
      vim.cmd("edit " .. html_file)
    else
      print("No corresponding HTML file found")
    end
  else
    print("Not an Angular component file")
  end
end

function vim.flxg.nggc()
  local name = vim.fn.input("Component name: ")
  if name ~= "" then
    vim.cmd("!ng g c " .. name)
  end
end

function vim.flxg.duplicate()
  -- Get the current file full path
  local filepath = vim.fn.expand('%:p')
  if filepath == '' then
    return
  end

  local newfile = vim.fn.input("Duplicate to: ", filepath)
  if newfile == '' or newfile == filepath then
    return
  end

	if vim.uv.fs_stat(newfile) then
		return
	end

  local cmd = string.format('cp %s %s', vim.fn.shellescape(filepath), vim.fn.shellescape(newfile))
  vim.fn.system(cmd)

  vim.cmd('edit ' .. vim.fn.fnameescape(newfile))
end

-- Expands the array/object/import-list/argument-list literal under the
-- cursor from a single line into one entry per line. Uses treesitter so it
-- works regardless of nesting or comma placement inside entries.
local multilinify_container_types = {
  array = true,
  object = true,
  named_imports = true,
  arguments = true,
}

function vim.flxg.multilinify()
  local ok, node = pcall(vim.treesitter.get_node)
  if not ok or not node then
    vim.notify("No treesitter node under cursor", vim.log.levels.WARN)
    return
  end

  while node and not multilinify_container_types[node:type()] do
    node = node:parent()
  end

  if not node then
    vim.notify("No array/object/import list found under cursor", vim.log.levels.WARN)
    return
  end

  local start_row, start_col, end_row, end_col = node:range()
  if start_row ~= end_row then
    vim.notify("Already multiline", vim.log.levels.INFO)
    return
  end

  local children = node:named_children()
  if #children == 0 then
    vim.notify("Nothing to expand", vim.log.levels.WARN)
    return
  end

  local bufnr = vim.api.nvim_get_current_buf()
  local full_text = vim.treesitter.get_node_text(node, bufnr)
  local open_char, close_char = full_text:sub(1, 1), full_text:sub(-1)

  local base_indent = (vim.api.nvim_buf_get_lines(bufnr, start_row, start_row + 1, false)[1] or ""):match("^%s*")
  local inner_indent = base_indent .. string.rep(" ", vim.fn.shiftwidth())

  local lines = { open_char }
  for _, child in ipairs(children) do
    table.insert(lines, inner_indent .. vim.treesitter.get_node_text(child, bufnr) .. ",")
  end
  table.insert(lines, base_indent .. close_char)

  vim.api.nvim_buf_set_text(bufnr, start_row, start_col, end_row, end_col, lines)
end

function vim.flxg.run_line()
  local lnum = vim.fn.line('.')
  local lines = {}
  while true do
    local line = vim.fn.getline(lnum)
    if line:sub(-1) == '\\' then
      table.insert(lines, line:sub(1, -2))
      lnum = lnum + 1
    else
      table.insert(lines, line)
      break
    end
  end
  local cmd = table.concat(lines, ' ')
  local output = vim.fn.systemlist(cmd)
  vim.cmd('new')
  vim.bo.buftype = 'nofile'
  vim.bo.bufhidden = 'wipe'
  vim.api.nvim_buf_set_lines(0, 0, -1, false, output)
end

-- Returns the exact visually selected text as a list of lines, plus the
-- (1-indexed) last buffer row the selection touches.
local function visual_selected_text(mode)
  local start_pos = vim.fn.getpos("'<")
  local end_pos = vim.fn.getpos("'>")
  local start_row, start_col = start_pos[2], start_pos[3]
  local end_row, end_col = end_pos[2], end_pos[3]

  if start_row > end_row or (start_row == end_row and start_col > end_col) then
    start_row, end_row = end_row, start_row
    start_col, end_col = end_col, start_col
  end

  if mode == 'V' then -- linewise: whole lines
    return vim.api.nvim_buf_get_lines(0, start_row - 1, end_row, false), end_row
  end

  if mode == '\22' then -- blockwise: same column range on every row
    local lo_col, hi_col = math.min(start_col, end_col), math.max(start_col, end_col)
    local lines = {}
    for row = start_row, end_row do
      local line = vim.api.nvim_buf_get_lines(0, row - 1, row, false)[1] or ''
      table.insert(lines, line:sub(lo_col, hi_col))
    end
    return lines, end_row
  end

  -- charwise: exact text, works for a partial single line or a span across lines
  local last_line = vim.api.nvim_buf_get_lines(0, end_row - 1, end_row, false)[1] or ''
  local clamped_end_col = math.min(end_col, #last_line)
  return vim.api.nvim_buf_get_text(0, start_row - 1, start_col - 1, end_row - 1, clamped_end_col, {}), end_row
end

-- Runs the current line (normal mode) or the exact visual selection
-- (charwise/linewise/blockwise) as a single shell script, then inserts the
-- output after it as comments using the buffer's commentstring, including a
-- "$ ..." line showing exactly what was executed. The block is wrapped in
-- blank lines so it forms its own paragraph (select/delete with vap/dap).
function vim.flxg.run_line_as_comment()
  local mode = vim.fn.mode()
  local cmd_lines, end_line

  if mode == 'v' or mode == 'V' or mode == '\22' then
    vim.cmd('normal! \27') -- leave visual mode so '< '> marks are set
    cmd_lines, end_line = visual_selected_text(mode)
  else
    local lnum = vim.fn.line('.')
    cmd_lines = {}
    while true do
      local line = vim.fn.getline(lnum)
      if line:sub(-1) == '\\' then
        table.insert(cmd_lines, line:sub(1, -2))
        lnum = lnum + 1
      else
        table.insert(cmd_lines, line)
        break
      end
    end
    end_line = lnum
  end

  local cmd = table.concat(cmd_lines, '\n')

  local uv = vim.uv or vim.loop
  local start_time = uv.hrtime()
  local output = vim.fn.systemlist(cmd)
  local elapsed_ms = math.floor((uv.hrtime() - start_time) / 1e6)

  local commentstring = vim.bo.commentstring
  if commentstring == '' then
    commentstring = '# %s'
  end

  local header = commentstring:format(os.date('%Y-%m-%d %H:%M:%S') .. ' executed in ' .. elapsed_ms .. 'ms')

  local commented = {}
  local prev_line = vim.api.nvim_buf_get_lines(0, end_line - 1, end_line, false)[1] or ''
  if not prev_line:match('^%s*$') then
    table.insert(commented, '')
  end
  table.insert(commented, header)
  for _, line in ipairs(cmd_lines) do
    table.insert(commented, commentstring:format('$ ' .. line))
  end
  for _, line in ipairs(output) do
    table.insert(commented, commentstring:format(line))
  end
  table.insert(commented, '')

  vim.api.nvim_buf_set_lines(0, end_line, end_line, false, commented)
end
