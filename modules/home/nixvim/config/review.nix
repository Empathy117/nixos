{
  plugins = {
    # 行级代码块覆盖审查（mini.diff）
    mini-diff = {
      enable = true;
      settings = {
        view = {
          style = "sign";
          signs = {
            add = "▎";
            change = "▎";
            delete = "";
          };
        };
        mappings = {
          apply = "gh";
          reset = "gH";
          textobject = "gh";
          goto_first = "[H";
          goto_prev = "[h";
          goto_next = "]h";
          goto_last = "]H";
        };
        options = {
          algorithm = "histogram";
          indent_heuristic = true;
          linematch = 60;
          wrap_goto = true;
        };
      };
    };

    # 文件树级 Diff 审查（展示 +/- 行数统计与双栏对比）
    codediff = {
      enable = true;
      settings.keymaps.view = {
        next_hunk = "]c";
        prev_hunk = "[c";
        next_file = "]f";
        prev_file = "[f";
      };
    };

    # 提供全缓冲区交互式 Git Blame 视图（关闭符号列避免与 mini.diff 重复）
    gitsigns = {
      enable = true;
      settings = {
        signcolumn = false;
        numhl = false;
        linehl = false;
        current_line_blame = false;
      };
    };
  };

  keymaps = [
    # ;g: 浮动弹窗调出 Lazygit
    {
      mode = "n";
      key = ";g";
      action.__raw = ''
        function()
          Snacks.lazygit()
        end
      '';
      options.desc = "Open Lazygit in floating window";
    }

    # <leader>gd: 切换 mini.diff 行内增删对照 Overlay 视图
    {
      mode = "n";
      key = "<leader>gd";
      action.__raw = ''
        function()
          require("mini.diff").toggle_overlay(0)
        end
      '';
      options.desc = "Toggle mini.diff inline overlay";
    }

    # ]c / [c: 在代码变动块间快速跳转（同时兼容原生 diff / CodeDiff 视图）
    {
      mode = "n";
      key = "]c";
      action.__raw = ''
        function()
          if vim.wo.diff then
            vim.cmd.normal({ "]c", bang = true })
          else
            require("mini.diff").goto_hunk("next")
          end
        end
      '';
      options.desc = "Next Git hunk";
    }
    {
      mode = "n";
      key = "[c";
      action.__raw = ''
        function()
          if vim.wo.diff then
            vim.cmd.normal({ "[c", bang = true })
          else
            require("mini.diff").goto_hunk("prev")
          end
        end
      '';
      options.desc = "Previous Git hunk";
    }

    # <leader>gh: 暂存/应用当前光标所在或选中的变动块
    {
      mode = "n";
      key = "<leader>gh";
      action = "ghgh";
      options = {
        remap = true;
        silent = true;
        desc = "Stage current Git hunk";
      };
    }
    {
      mode = "x";
      key = "<leader>gh";
      action = "gh";
      options = {
        remap = true;
        silent = true;
        desc = "Stage selected Git hunk lines";
      };
    }

    # <leader>dv: 开启文件树级 Diff 视图（CodeDiff）
    {
      mode = "n";
      key = "<leader>dv";
      action = "<cmd>CodeDiff<cr>";
      options = {
        silent = true;
        desc = "Open CodeDiff review view";
      };
    }

    # <leader>gb: 浮窗查看单行 Git Blame 提交记录
    {
      mode = "n";
      key = "<leader>gb";
      action.__raw = ''
        function()
          Snacks.git.blame_line()
        end
      '';
      options.desc = "Git blame current line";
    }

    # <leader>gB: 查看整个缓冲区 Git Blame 提交记录
    {
      mode = "n";
      key = "<leader>gB";
      action = "<cmd>Gitsigns blame<cr>";
      options = {
        silent = true;
        desc = "Git blame entire buffer";
      };
    }
  ];
}
