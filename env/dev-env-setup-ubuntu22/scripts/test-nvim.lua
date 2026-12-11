local ok, err = pcall(function()
  assert(vim.wait(30000, function() return #vim.lsp.get_clients({ bufnr = 0, name = "clangd" }) > 0 end, 100), "clangd did not attach")
  local client = vim.lsp.get_clients({ bufnr = 0, name = "clangd" })[1]
  local uri = vim.uri_from_bufnr(0)
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local line, col
  for i, value in ipairs(lines) do
    local start = value:find("checked_add", 1, true)
    if start then line, col = i - 1, start - 1; break end
  end
  assert(line, "test symbol missing")
  local params = { textDocument = { uri = uri }, position = { line = line, character = col + 3 } }
  local def = client:request_sync("textDocument/definition", params, 20000, 0)
  assert(def and not def.err and def.result and #def.result > 0, vim.inspect(def))
  params.context = { includeDeclaration = true }
  local refs = client:request_sync("textDocument/references", params, 20000, 0)
  assert(refs and not refs.err and #refs.result >= 1, vim.inspect(refs))
  local completion = client:request_sync("textDocument/completion", { textDocument = { uri = uri }, position = { line = line, character = col + 3 } }, 20000, 0)
  assert(completion and not completion.err and completion.result, vim.inspect(completion))
  local rename = client:request_sync("textDocument/rename", { textDocument = { uri = uri }, position = { line = line, character = col + 3 }, newName = "checked_sum" }, 20000, 0)
  assert(rename and not rename.err and rename.result, vim.inspect(rename))
  local format = client:request_sync("textDocument/formatting", { textDocument = { uri = uri }, options = { tabSize = 2, insertSpaces = true } }, 20000, 0)
  assert(format and not format.err, vim.inspect(format))
  vim.api.nvim_buf_set_lines(0, -1, -1, false, { "this_is_an_intentional_invalid_cpp_token" })
  assert(vim.wait(15000, function() return #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.ERROR }) > 0 end, 100), "No live error diagnostic")
  require("lazy").load({ plugins = { "nvim-dap", "nvim-dap-ui", "gitsigns.nvim" } })
  if vim.fn.isdirectory(vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":h:h") .. "/.git") == 1 then
    require("gitsigns").attach()
    assert(vim.wait(10000, function()
      local status = vim.b.gitsigns_status_dict
      return status and ((status.added or 0) + (status.changed or 0)) > 0
    end, 100), "gitsigns did not detect buffer modification")
    print("PASS: gitsigns detects modified lines")
  end
  assert(require("dap").configurations.cpp[1].type == "gdb")
  assert(require("dap").configurations.cpp[2].request == "attach")
  assert(vim.fn.maparg("<F5>", "n") ~= "", "F5 missing")
  assert(pcall(vim.treesitter.get_parser, 0, "cpp"), "cpp parser missing")
  print("PASS: Neovim clangd attach, definition, references, completion response, rename edits, formatting response, live diagnostics, GDB config, F5 and C++ parser")
end)
if not ok then print(err); vim.cmd("cquit 1") else vim.cmd("qa!") end
