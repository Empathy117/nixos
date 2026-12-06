{
  globals = {
    mapleader = " ";
    maplocalleader = " ";
  };

  opts = {
    clipboard = "unnamedplus";
    number = true;
    relativenumber = true;
    cursorline = true;
    signcolumn = "yes";
    termguicolors = true;

    # 搜索与持久化撤销
    ignorecase = true;
    smartcase = true;
    undofile = true;
    autoread = true;
    inccommand = "split";

    # 分屏默认方向
    splitright = true;
    splitbelow = true;

    # 编辑与缩进体验
    expandtab = true;
    shiftwidth = 2;
    tabstop = 2;
    smartindent = true;
    wrap = false;
    scrolloff = 8;
    sidescrolloff = 8;
    updatetime = 200;
    timeoutlen = 350;

    # 代码折叠（配合 Treesitter 折叠表达式，默认展开）
    foldenable = true;
    foldlevel = 99;
    foldlevelstart = 99;
  };

  autoGroups = {
    agentic_cursorline.clear = true;
    agentic_yank.clear = true;
    agentic_autoread.clear = true;
  };

  autoCmd = [
    # 仅在当前激活窗口显示 cursorline
    {
      event = [
        "VimEnter"
        "WinEnter"
        "BufWinEnter"
      ];
      group = "agentic_cursorline";
      desc = "Show cursorline only in active window";
      callback.__raw = ''
        function()
          vim.wo.cursorline = true
        end
      '';
    }
    {
      event = [ "WinLeave" ];
      group = "agentic_cursorline";
      desc = "Hide cursorline in inactive windows";
      callback.__raw = ''
        function()
          vim.wo.cursorline = false
        end
      '';
    }

    # 被复制文本短暂闪烁提示（Flash yanked text）
    {
      event = [ "TextYankPost" ];
      group = "agentic_yank";
      desc = "Flash yanked text";
      callback.__raw = ''
        function()
          (vim.hl or vim.highlight).on_yank({ timeout = 180 })
        end
      '';
    }

    # Agent 修改磁盘文件后自动同步刷新缓冲区
    {
      event = [
        "FocusGained"
        "BufEnter"
        "CursorHold"
      ];
      group = "agentic_autoread";
      desc = "Reload buffers changed externally by AI agents";
      callback.__raw = ''
        function()
          if vim.fn.getcmdwintype() == "" then
            vim.cmd("silent! checktime")
          end
        end
      '';
    }
  ];

  # 启用 Neovim 0.12 原生 ui2 消息行为
  extraConfigLua = ''
    pcall(function()
      require("vim._core.ui2").enable({ enable = true })
    end)
  '';
}
