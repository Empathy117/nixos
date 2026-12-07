{
  plugins.mini-surround = {
    enable = true;
    settings.respect_selection_type = true;

    # 保留 sf（Oil）和 sh（分屏跳转）。
    settings.mappings = {
      find = "s]";
      find_left = "s[";
      highlight = "sH";
    };
  };

  keymaps = [
    # mini.surround 默认会将单独的 s 设为 <Nop>，这里保留原生替换操作。
    {
      mode = [
        "n"
        "x"
      ];
      key = "s";
      action = "s";
      options.noremap = true;
    }

    # 取消搜索高亮
    {
      mode = "n";
      key = "<Esc>";
      action = "<cmd>nohlsearch<cr>";
      options = {
        silent = true;
        desc = "Clear search highlight";
      };
    }

    # 分屏创建（ss 横屏分割，sv 垂直分割）
    {
      mode = "n";
      key = "ss";
      action = "<cmd>split<cr>";
      options = {
        silent = true;
        desc = "Split window horizontally";
      };
    }
    {
      mode = "n";
      key = "sv";
      action = "<cmd>vsplit<cr>";
      options = {
        silent = true;
        desc = "Split window vertically";
      };
    }

    # 分屏间跳转（sh / sj / sk / sl）
    {
      mode = "n";
      key = "sh";
      action = "<C-w>h";
      options = {
        silent = true;
        desc = "Focus left split";
      };
    }
    {
      mode = "n";
      key = "sj";
      action = "<C-w>j";
      options = {
        silent = true;
        desc = "Focus lower split";
      };
    }
    {
      mode = "n";
      key = "sk";
      action = "<C-w>k";
      options = {
        silent = true;
        desc = "Focus upper split";
      };
    }
    {
      mode = "n";
      key = "sl";
      action = "<C-w>l";
      options = {
        silent = true;
        desc = "Focus right split";
      };
    }

    # 标签页新建与切换
    {
      mode = "n";
      key = "te";
      action = "<cmd>tabedit<cr>";
      options = {
        silent = true;
        desc = "Open new tab";
      };
    }
    {
      mode = "n";
      key = "<Tab>";
      action = "<cmd>tabnext<cr>";
      options = {
        silent = true;
        desc = "Next tab";
      };
    }
    {
      mode = "n";
      key = "<S-Tab>";
      action = "<cmd>tabprev<cr>";
      options = {
        silent = true;
        desc = "Previous tab";
      };
    }

    # 删除文本时不覆盖 Yank 剪贴板寄存器
    {
      mode = [
        "n"
        "x"
      ];
      key = "x";
      action = "\"_x";
      options = {
        silent = true;
        desc = "Delete char without yanking";
      };
    }
    {
      mode = [
        "n"
        "x"
      ];
      key = "<leader>d";
      action = "\"_d";
      options = {
        silent = true;
        desc = "Delete without yanking";
      };
    }

    # 快速关闭未使用的隐藏缓冲区（未保存与当前窗口可见的缓冲区保持开启）
    {
      mode = "n";
      key = "<leader>bd";
      action.__raw = ''
        function()
          local visible = {}
          for _, win in ipairs(vim.api.nvim_list_wins()) do
            visible[vim.api.nvim_win_get_buf(win)] = true
          end

          local closed = 0
          for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            if
              vim.api.nvim_buf_is_loaded(buf)
              and vim.bo[buf].buflisted
              and not visible[buf]
              and not vim.bo[buf].modified
              and vim.bo[buf].buftype == ""
            then
              local ok = pcall(vim.api.nvim_buf_delete, buf, { force = false })
              if ok then
                closed = closed + 1
              end
            end
          end

          vim.notify(string.format("Closed %d unused hidden buffer(s)", closed))
        end
      '';
      options.desc = "Close unused hidden buffers (keep unsaved)";
    }

    # 关闭当前缓冲区但保持分屏布局不塌陷
    {
      mode = "n";
      key = "<leader>bD";
      action.__raw = ''
        function()
          Snacks.bufdelete()
        end
      '';
      options.desc = "Delete current buffer";
    }
  ];
}
