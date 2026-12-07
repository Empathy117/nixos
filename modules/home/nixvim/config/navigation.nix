{
  # Oil 文件管理器：支持显示图标、权限、文件大小与修改时间
  plugins.oil = {
    enable = true;
    settings = {
      default_file_explorer = true;
      delete_to_trash = true;
      skip_confirm_for_simple_edits = true;
      columns = [
        "icon"
        "permissions"
        "size"
        "mtime"
      ];
      view_options = {
        show_hidden = true;
        natural_order = true;
        is_always_hidden.__raw = ''
          function(name, _)
            return name == ".." or name == ".git"
          end
        '';
      };
      win_options = {
        wrap = false;
        cursorcolumn = false;
      };
      keymaps = {
        "q" = "actions.close";
        "<C-p>" = "actions.preview";
      };
    };
  };

  plugins.flash = {
    enable = true;
    # 保留原有的 f/t 字符跳转，以及分号开头的 Picker 按键。
    settings.modes.char.enabled = false;
  };

  keymaps = [
    # sf: 打开 Oil 并开启实时预览窗口
    {
      mode = "n";
      key = "sf";
      action.__raw = ''
        function()
          local oil = require("oil")
          local ok = pcall(oil.open, nil, { preview = {} })
          if not ok then
            oil.open()
          end
        end
      '';
      options.desc = "Open Oil file explorer with live preview";
    }

    {
      mode = [
        "n"
        "x"
        "o"
      ];
      key = ";s";
      action.__raw = ''
        function()
          require("flash").jump()
        end
      '';
      options.desc = "Flash jump to text";
    }
    {
      mode = [
        "n"
        "x"
        "o"
      ];
      key = ";S";
      action.__raw = ''
        function()
          require("flash").treesitter()
        end
      '';
      options.desc = "Flash select Treesitter node";
    }

    # ;f: 快速查找文件（包含隐藏文件）
    {
      mode = "n";
      key = ";f";
      action.__raw = ''
        function()
          Snacks.picker.files({ hidden = true, ignored = false })
        end
      '';
      options.desc = "Find files (including hidden)";
    }

    # ;r: 全局实时搜索（Live grep）
    {
      mode = "n";
      key = ";r";
      action.__raw = ''
        function()
          Snacks.picker.grep({ hidden = true })
        end
      '';
      options.desc = "Live grep across workspace";
    }

    # ;;: 重新打开上一次的 Picker
    {
      mode = "n";
      key = ";;";
      action.__raw = ''
        function()
          Snacks.picker.resume()
        end
      '';
      options.desc = "Resume last picker";
    }

    # \\: 列出当前打开的缓冲区
    {
      mode = "n";
      key = "\\\\";
      action.__raw = ''
        function()
          Snacks.picker.buffers()
        end
      '';
      options.desc = "List open buffers";
    }

    # ;h: 列出当前工作区 Git hunks
    {
      mode = "n";
      key = ";h";
      action.__raw = ''
        function()
          Snacks.picker.git_diff()
        end
      '';
      options.desc = "List Git diff hunks";
    }

    # ;t: 快速检索所有 TODO / FIXME 注释
    {
      mode = "n";
      key = ";t";
      action.__raw = ''
        function()
          Snacks.picker.todo_comments()
        end
      '';
      options.desc = "Search TODO/FIXME comments";
    }
  ];
}
