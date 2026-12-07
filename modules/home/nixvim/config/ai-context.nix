{
  extraConfigLua = ''
    do
      local M_ai_diag = {}

      -- 利用 Treesitter 尝试获取当前光标外层最近的作用域签名（函数/方法/类/结构体）
      local function get_enclosing_signature(bufnr, row_0)
        local line_text = vim.api.nvim_buf_get_lines(bufnr, row_0, row_0 + 1, false)[1] or ""
        local first_non_ws = (line_text:find("%S") or 1) - 1
        local ok, node = pcall(vim.treesitter.get_node, { bufnr = bufnr, pos = { row_0, first_non_ws } })
        if not ok or not node then
          return nil
        end

        local target_types = {
          function_declaration = true,
          function_definition = true,
          method_declaration = true,
          method_definition = true,
          arrow_function = true,
          function_item = true, -- Rust fn
          impl_item = true, -- Rust impl
          struct_item = true, -- Rust struct
          trait_item = true, -- Rust trait
          class_declaration = true,
          class_definition = true, -- Python class
          class_specifier = true, -- C++ class
          struct_specifier = true, -- C/C++ struct
          interface_declaration = true,
        }

        local curr = node
        while curr do
          if target_types[curr:type()] then
            local start_row = curr:range()
            if start_row < row_0 then
              local sig_line = vim.api.nvim_buf_get_lines(bufnr, start_row, start_row + 1, false)[1]
              if sig_line then
                return string.format("Line %d: %s", start_row + 1, vim.trim(sig_line))
              end
            end
          end
          curr = curr:parent()
        end
        return nil
      end

      -- 格式化单条诊断信息（兼容多行 message，如 vtsls / rust-analyzer / clangd）
      local function format_diagnostic(d)
        local severities = { "ERROR", "WARN", "INFO", "HINT" }
        local sev = severities[d.severity] or "INFO"
        local source = d.source or "LSP"
        local code = d.code and (" [" .. tostring(d.code) .. "]") or ""
        local loc = string.format("L%d:%d", d.lnum + 1, d.col + 1)

        -- 处理多行报错信息，保持 Markdown 列表缩进
        local msg = d.message:gsub("\n", "\n  ")
        return string.format("- **[%s]** `%s` (%s%s): %s", sev, loc, source, code, msg)
      end

      -- 1. 抓取当前行或可视选区的诊断与上下文 (<leader>ce)
      function M_ai_diag.copy_context_diagnostics(is_visual)
        local bufnr = vim.api.nvim_get_current_buf()
        local total_lines = vim.api.nvim_buf_line_count(bufnr)
        local start_line, end_line, diag_start, diag_end

        if is_visual then
          local v_start = vim.fn.line("v")
          local v_end = vim.fn.line(".")
          diag_start = math.min(v_start, v_end)
          diag_end = math.max(v_start, v_end)
          start_line = diag_start
          end_line = diag_end
          vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", false)
        else
          local curr = vim.fn.line(".")
          diag_start = curr
          diag_end = curr
          local radius = 6
          start_line = math.max(1, curr - radius)
          end_line = math.min(total_lines, curr + radius)
        end

        -- 收集目标行区间内的所有诊断（兼容跨行诊断）
        local all_diags = vim.diagnostic.get(bufnr)
        local matched_diags = {}
        local error_lines = {}

        for _, d in ipairs(all_diags) do
          local d_start = d.lnum + 1
          local d_end = (d.end_lnum or d.lnum) + 1
          if d_start <= diag_end and d_end >= diag_start then
            table.insert(matched_diags, d)
            error_lines[d_start] = true
          end
        end

        if #matched_diags == 0 then
          vim.notify("所选行/当前行没有发现 LSP 诊断信息", vim.log.levels.WARN)
          return
        end

        -- 按严重程度优先、行号其次排序
        table.sort(matched_diags, function(a, b)
          if a.severity ~= b.severity then
            return a.severity < b.severity
          end
          return a.lnum < b.lnum
        end)

        local diag_lines = {}
        for _, d in ipairs(matched_diags) do
          table.insert(diag_lines, format_diagnostic(d))
        end

        local raw_lines = vim.api.nvim_buf_get_lines(bufnr, start_line - 1, end_line, false)
        local numbered_code = {}
        for i, line in ipairs(raw_lines) do
          local lnum = start_line + i - 1
          local marker = error_lines[lnum] and "-->" or "   "
          table.insert(numbered_code, string.format("%4d %s | %s", lnum, marker, line))
        end

        local filepath = vim.fn.expand("%:.")
        if filepath == "" then
          filepath = "[No Name]"
        end
        local filetype = vim.bo.filetype ~= "" and vim.bo.filetype or "text"
        local sig = get_enclosing_signature(bufnr, start_line - 1)

        -- 使用 table 拼装，规避 Lua [[ ]] 与 Nix 多行字符串转义冲突
        local fence = string.rep("`", 3)
        local parts = {
          string.format("### LSP Diagnostics in `%s` (Lines %d-%d)", filepath, start_line, end_line),
          "",
          "**Diagnostics:**",
          table.concat(diag_lines, "\n"),
        }

        if sig then
          table.insert(parts, "")
          table.insert(parts, "**Enclosing Scope:** `" .. sig .. "`")
        end

        table.insert(parts, "")
        table.insert(parts, "**Code Context:**")
        table.insert(parts, fence .. filetype)
        table.insert(parts, table.concat(numbered_code, "\n"))
        table.insert(parts, fence)

        local payload = table.concat(parts, "\n")
        vim.fn.setreg("+", payload)
        vim.notify(
          string.format("已复制 %d 条 LSP 诊断及上下文 (%s:%d-%d)", #matched_diags, filepath, start_line, end_line),
          vim.log.levels.INFO
        )
      end

      -- 2. 汇总整个 Workspace 当前已加载 Buffer 的所有 ERROR (<leader>cE)
      function M_ai_diag.copy_workspace_errors()
        local diags = vim.diagnostic.get(nil, { severity = vim.diagnostic.severity.ERROR })
        if #diags == 0 then
          vim.notify("当前工作区没有 ERROR 级别的诊断", vim.log.levels.INFO)
          return
        end

        -- 按 buffer 分组
        local by_buf = {}
        local bufnrs = {}
        for _, d in ipairs(diags) do
          if not by_buf[d.bufnr] then
            by_buf[d.bufnr] = {}
            table.insert(bufnrs, d.bufnr)
          end
          table.insert(by_buf[d.bufnr], d)
        end

        local rel_names = {}
        for _, bufnr in ipairs(bufnrs) do
          local name = vim.api.nvim_buf_get_name(bufnr)
          rel_names[bufnr] = name ~= "" and vim.fn.fnamemodify(name, ":.") or ("[Buf " .. bufnr .. "]")
        end
        table.sort(bufnrs, function(a, b)
          return rel_names[a] < rel_names[b]
        end)

        local parts = { string.format("### Workspace LSP Errors (%d total)", #diags), "" }
        for _, bufnr in ipairs(bufnrs) do
          local list = by_buf[bufnr]
          table.insert(parts, string.format("#### `%s`", rel_names[bufnr]))

          table.sort(list, function(a, b)
            return a.lnum < b.lnum
          end)
          for _, d in ipairs(list) do
            table.insert(parts, format_diagnostic(d))
            if vim.api.nvim_buf_is_loaded(bufnr) then
              local line_text = vim.api.nvim_buf_get_lines(bufnr, d.lnum, d.lnum + 1, false)[1] or ""
              if line_text ~= "" then
                table.insert(parts, string.format("  > `%s`", vim.trim(line_text)))
              end
            end
          end
          table.insert(parts, "")
        end

        vim.fn.setreg("+", table.concat(parts, "\n"))
        vim.notify(string.format("已汇总工作区 %d 个报错到剪贴板！", #diags), vim.log.levels.INFO)
      end

      _G.AiDiag = M_ai_diag
    end
  '';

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

    # <leader>ce: 抓取当前行或可视选区的 LSP 诊断 + Treesitter 外层签名 + 代码上下文
    {
      mode = "n";
      key = "<leader>ce";
      action.__raw = "function() _G.AiDiag.copy_context_diagnostics(false) end";
      options = {
        desc = "Copy line LSP diagnostics & context for AI";
        silent = true;
      };
    }
    {
      mode = "x";
      key = "<leader>ce";
      action.__raw = "function() _G.AiDiag.copy_context_diagnostics(true) end";
      options = {
        desc = "Copy selection LSP diagnostics & context for AI";
        silent = true;
      };
    }

    # <leader>cE: 汇总当前工作区已加载 Buffer 的所有 ERROR 诊断
    {
      mode = "n";
      key = "<leader>cE";
      action.__raw = "function() _G.AiDiag.copy_workspace_errors() end";
      options = {
        desc = "Copy all workspace LSP errors for AI";
        silent = true;
      };
    }
  ];
}
