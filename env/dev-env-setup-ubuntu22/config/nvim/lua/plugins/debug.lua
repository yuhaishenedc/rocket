return {
  { "mfussenegger/nvim-dap",
    keys = {
      { "<F5>", function() require("dap").continue() end, desc = "Debug Continue" },
      { "<F9>", function() require("dap").toggle_breakpoint() end, desc = "Debug Breakpoint" },
      { "<F10>", function() require("dap").step_over() end, desc = "Debug Step Over" },
      { "<F11>", function() require("dap").step_into() end, desc = "Debug Step Into" },
      { "<S-F11>", function() require("dap").step_out() end, desc = "Debug Step Out" },
    },
    opts = function()
      local dap = require("dap")
      dap.adapters.gdb = { type = "executable", command = "gdb", args = { "--interpreter=dap", "--eval-command=set print pretty on" } }
      local program = function() return vim.fn.input("Executable: ", vim.fn.getcwd() .. "/build/cpp-demo", "file") end
      local cwd = function() return vim.fn.input("Working directory: ", vim.fn.getcwd(), "dir") end
      for _, lang in ipairs({ "c", "cpp" }) do
        dap.configurations[lang] = {
          { name = "GDB launch", type = "gdb", request = "launch", program = program, cwd = cwd,
            args = function()
              local raw = vim.fn.input('Arguments as JSON array: ', '[]')
              local args = vim.json.decode(raw)
              assert(type(args) == "table", "Expected a JSON array")
              return args
            end, stopAtBeginningOfMainSubprogram = true },
          { name = "GDB attach", type = "gdb", request = "attach", program = program,
            pid = require("dap.utils").pick_process, cwd = cwd },
        }
      end
    end,
  },
}
