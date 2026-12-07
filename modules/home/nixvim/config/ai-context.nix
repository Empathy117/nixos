{
  keymaps = [
    # <leader>yf: 快速复制当前文件的“相对路径:行号”（Visual 模式支持行号范围）
    {
      mode = "n";
      key = "<leader>yf";
      action.__raw = ''
        function()
          local path = vim.fn.expand("%:.")
          if path == "" then
            vim.notify("Current buffer has no file path", vim.log.levels.WARN)
            return
          end
          local line = vim.fn.line(".")
          local result = string.format("%s:%d", path, line)
          vim.fn.setreg("+", result)
          vim.notify("Copied: " .. result)
        end
      '';
      options.desc = "Copy relative path:line";
    }
    {
      mode = "x";
      key = "<leader>yf";
      action.__raw = ''
        function()
          local path = vim.fn.expand("%:.")
          if path == "" then
            vim.notify("Current buffer has no file path", vim.log.levels.WARN)
            return
          end
          local l1 = vim.fn.line("v")
          local l2 = vim.fn.line(".")
          if l1 > l2 then
            l1, l2 = l2, l1
          end
          local result = (l1 == l2)
            and string.format("%s:%d", path, l1)
            or string.format("%s:%d-%d", path, l1, l2)
          vim.fn.setreg("+", result)
          vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", false)
          vim.notify("Copied: " .. result)
        end
      '';
      options.desc = "Copy relative path:start-end";
    }

    # <leader>yp: 快速复制文件的绝对路径
    {
      mode = "n";
      key = "<leader>yp";
      action.__raw = ''
        function()
          local path = vim.fn.expand("%:p")
          if path == "" then
            vim.notify("Current buffer has no file path", vim.log.levels.WARN)
            return
          end
          vim.fn.setreg("+", path)
          vim.notify("Copied full path: " .. path)
        end
      '';
      options.desc = "Copy absolute file path";
    }

    # <leader>ya: 一键复制当前文件的全部内容到系统剪贴板
    {
      mode = "n";
      key = "<leader>ya";
      action.__raw = ''
        function()
          local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
          local content = table.concat(lines, "\n")
          vim.fn.setreg("+", content)
          vim.notify("Copied entire file to clipboard!", vim.log.levels.INFO)
        end
      '';
      options.desc = "Yank entire file to clipboard";
    }

    # <leader>j: 在圆角浮动窗口中查看 package.json（若无则智能回退至当前语言栈清单文件）
    {
      mode = "n";
      key = "<leader>j";
      action.__raw = ''
        function()
          local buf_path = vim.api.nvim_buf_get_name(0)
          local start_dir = buf_path ~= "" and vim.fs.dirname(buf_path) or vim.fn.getcwd()
          local manifests = {
            "package.json",
            "Cargo.toml",
            "pyproject.toml",
            "CMakeLists.txt",
            "flake.nix",
          }

          local target = nil
          for _, name in ipairs(manifests) do
            local found = vim.fs.find(name, { path = start_dir, upward = true })[1]
            if found then
              target = found
              break
            end
          end

          if not target then
            vim.notify("No package.json or project manifest found upward", vim.log.levels.WARN)
            return
          end

          local buf = vim.fn.bufadd(target)
          vim.fn.bufload(buf)
          local width = math.min(110, math.floor(vim.o.columns * 0.8))
          local height = math.min(36, math.floor(vim.o.lines * 0.8))
          local win = vim.api.nvim_open_win(buf, true, {
            relative = "editor",
            width = width,
            height = height,
            row = math.floor((vim.o.lines - height) / 2) - 1,
            col = math.floor((vim.o.columns - width) / 2),
            style = "minimal",
            border = "rounded",
            title = " " .. vim.fn.fnamemodify(target, ":.") .. " ",
            title_pos = "center",
          })
          vim.wo[win].number = true
          vim.wo[win].relativenumber = false

          local close_float = function()
            if vim.api.nvim_win_is_valid(win) then
              vim.api.nvim_win_close(win, true)
            end
          end
          vim.keymap.set("n", "q", close_float, { buffer = buf, nowait = true, silent = true })
          vim.keymap.set("n", "<Esc>", close_float, { buffer = buf, nowait = true, silent = true })
        end
      '';
      options.desc = "Open package.json / project manifest in popup";
    }

    # <leader>cc: Normal 模式复制整文件为 Markdown 代码块（供 AI 使用）；Visual 模式复制选中代码为带文件名和行号属性的 Markdown 代码块
    {
      mode = "n";
      key = "<leader>cc";
      action.__raw = ''
        function()
          local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
          local content = table.concat(lines, "\n")
          local ft = vim.bo.filetype or ""
          local filename = vim.fn.expand("%:.")
          if filename == "" then
            filename = "[No Name]"
          end

          local md = string.format("### File: %s\n```%s\n%s\n```", filename, ft, content)
          vim.fn.setreg("+", md)
          vim.notify("Copied file as Markdown for AI!", vim.log.levels.INFO)
        end
      '';
      options.desc = "Copy entire file formatted for AI";
    }
    {
      mode = "x";
      key = "<leader>cc";
      action.__raw = ''
        function()
          local path = vim.fn.expand("%:.")
          if path == "" then
            path = "[No Name]"
          end
          local l1 = vim.fn.line("v")
          local l2 = vim.fn.line(".")
          if l1 > l2 then
            l1, l2 = l2, l1
          end

          local lines = vim.api.nvim_buf_get_lines(0, l1 - 1, l2, false)
          local content = table.concat(lines, "\n")
          local ft = vim.bo.filetype or ""
          local range = (l1 == l2) and tostring(l1) or string.format("%d-%d", l1, l2)
          local md = string.format("```%s title=\"%s:%s\"\n%s\n```", ft, path, range, content)

          vim.fn.setreg("+", md)
          vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", false)
          vim.notify(string.format("Copied Markdown block (%s:%s)", path, range))
        end
      '';
      options.desc = "Copy selection as titled Markdown code block";
    }
  ];
}
