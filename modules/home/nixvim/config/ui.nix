{ pkgs, ... }:
{
  # Solarized Osaka 鲜艳透明主题
  colorschemes.solarized-osaka = {
    enable = true;
    settings = {
      transparent = true;
      terminal_colors = true;
      styles = {
        comments.italic = true;
        keywords.italic = false;
        sidebars = "transparent";
        floats = "transparent";
      };
    };
  };

  extraPlugins = [
    pkgs.vimPlugins.incline-nvim
  ];

  plugins = {
    # 图标统一由 mini.icons 提供，并兼容模拟 web-devicons
    mini-icons = {
      enable = true;
      mockDevIcons = true;
    };

    # 全局单状态栏
    lualine = {
      enable = true;
      settings = {
        options = {
          theme = "solarized-osaka";
          globalstatus = true;
          section_separators = {
            left = "";
            right = "";
          };
          component_separators = {
            left = "";
            right = "";
          };
        };
        sections = {
          lualine_a = [ "mode" ];
          lualine_b = [ "branch" ];
          lualine_c = [
            {
              __unkeyed-1 = "filetype";
              icon_only = true;
              separator = "";
              padding = {
                left = 1;
                right = 0;
              };
            }
            {
              __unkeyed-1 = "filename";
              path = 1;
              symbols = {
                modified = " [+]";
                readonly = " ";
                unnamed = "[No Name]";
              };
            }
          ];
          lualine_x = [
            "diagnostics"
            "filetype"
          ];
          lualine_y = [ "progress" ];
          lualine_z = [ "location" ];
        };
      };
    };

    # Hex / RGB / HSL 颜色直接背景着色高亮
    highlight-colors = {
      enable = true;
      settings = {
        render = "background";
        enable_hex = true;
        enable_short_hex = true;
        enable_rgb = true;
        enable_hsl = true;
        enable_hsl_without_function = true;
        enable_var_usage = true;
        enable_named_colors = false;
        enable_tailwind = true;
      };
    };

    # TODO / FIXME / HACK 注释高亮
    todo-comments = {
      enable = true;
      settings.signs = true;
    };

    # Snacks 视觉与基础交互增强：缩进线、状态列、光标词高亮、vim.notify、Picker、Lazygit
    snacks = {
      enable = true;
      settings = {
        bigfile.enabled = true;
        quickfile.enabled = true;
        indent = {
          enabled = true;
          animate.enabled = false;
        };
        statuscolumn = {
          enabled = true;
          left = [
            "mark"
            "sign"
          ];
          right = [
            "fold"
            "git"
          ];
          folds = {
            open = true;
            git_hl = false;
          };
        };
        words = {
          enabled = true;
          debounce = 150;
        };
        notifier = {
          enabled = true;
          timeout = 3000;
          style = "compact";
        };
        picker = {
          enabled = true;
          ui_select = true;
        };
        lazygit.enabled = true;
      };
    };
  };

  extraConfigLua = ''
    -- 1) 梯形风格 Tabline（/‾‾‾\ 斜切梯形标签，且在 Oil 模式下直观展示当前目录）
    do
      local function set_tabline_highlights()
        local sel_bg = "#268bd2"
        local sel_fg = "#002b36"
        local norm_bg = "#073642"
        local norm_fg = "#839496"

        vim.api.nvim_set_hl(0, "AgenticTabSel", { fg = sel_fg, bg = sel_bg, bold = true })
        vim.api.nvim_set_hl(0, "AgenticTabSelEdge", { fg = sel_bg, bg = "NONE" })
        vim.api.nvim_set_hl(0, "AgenticTabNorm", { fg = norm_fg, bg = norm_bg })
        vim.api.nvim_set_hl(0, "AgenticTabNormEdge", { fg = norm_bg, bg = "NONE" })
        vim.api.nvim_set_hl(0, "AgenticTabFill", { fg = norm_fg, bg = "NONE" })
      end

      set_tabline_highlights()
      vim.api.nvim_create_autocmd("ColorScheme", {
        callback = set_tabline_highlights,
      })

      function _G.AgenticTabline()
        local parts = {}
        local current_tab = vim.api.nvim_get_current_tabpage()
        local tabs = vim.api.nvim_list_tabpages()
        local ok_icons, mini_icons = pcall(require, "mini.icons")

        for idx, tab in ipairs(tabs) do
          local is_sel = (tab == current_tab)
          local win = vim.api.nvim_tabpage_get_win(tab)
          local buf = vim.api.nvim_win_get_buf(win)
          local ft = vim.bo[buf].filetype
          local label = ""
          local icon = ""

          if ft == "oil" then
            local ok_oil, oil = pcall(require, "oil")
            local dir = ok_oil and oil.get_current_dir(buf) or nil
            label = dir and vim.fn.fnamemodify(dir:gsub("/$", ""), ":~") or "oil"
            icon = "󰉋 "
          else
            local name = vim.api.nvim_buf_get_name(buf)
            if name == "" then
              label = "[No Name]"
            else
              label = vim.fn.fnamemodify(name, ":t")
              if ok_icons then
                local glyph = mini_icons.get("file", name)
                icon = (glyph and glyph ~= "") and (glyph .. " ") or ""
              end
            end
          end

          local modified = vim.bo[buf].modified and " [+]" or ""
          local body_hl = is_sel and "%#AgenticTabSel#" or "%#AgenticTabNorm#"
          local edge_hl = is_sel and "%#AgenticTabSelEdge#" or "%#AgenticTabNormEdge#"

          --  (U+E0BA) 左斜边 + 标签主体 +  (U+E0B8) 右斜边 构成对称梯形
          table.insert(
            parts,
            string.format(
              "%%%dT%s%s %d:%s%s%s %s%%#AgenticTabFill# ",
              idx,
              edge_hl,
              body_hl,
              idx,
              icon,
              label,
              modified,
              edge_hl
            )
          )
        end

        -- 右侧常驻当前工作目录（当处于 Oil 缓冲区时实时反映所在目录）
        local cur_buf = vim.api.nvim_get_current_buf()
        local cwd = vim.fn.getcwd()
        if vim.bo[cur_buf].filetype == "oil" then
          local ok_oil, oil = pcall(require, "oil")
          local oil_dir = ok_oil and oil.get_current_dir(cur_buf) or nil
          if oil_dir then
            cwd = oil_dir:gsub("/$", "")
          end
        end
        local short_cwd = vim.fn.fnamemodify(cwd, ":~")
        table.insert(parts, "%=%#AgenticTabFill# 󰉖 " .. short_cwd .. " ")

        return table.concat(parts)
      end

      vim.o.showtabline = 2
      vim.o.tabline = "%!v:lua.AgenticTabline()"
    end

    -- 2) Incline 分屏窗口精简路径浮标（如 lua/…/file，未保存显示 [+]，光标到达该行时自动隐藏）
    do
      local ok_incline, incline = pcall(require, "incline")
      if ok_incline then
        incline.setup({
          window = {
            padding = 0,
            margin = { horizontal = 1, vertical = 0 },
          },
          hide = {
            cursorline = true,
          },
          ignore = {
            buftypes = "special",
            filetypes = {
              "oil",
              "lazygit",
              "codediff-explorer",
            },
            unlisted_buffers = true,
          },
          render = function(props)
            local bufname = vim.api.nvim_buf_get_name(props.buf)
            if bufname == "" then
              return "[No Name]"
            end

            local rel = vim.fn.fnamemodify(bufname, ":.")
            local segments = vim.split(rel, "/", { plain = true })
            local display_path = rel
            if #segments > 3 then
              display_path = segments[1] .. "/…/" .. segments[#segments - 1] .. "/" .. segments[#segments]
            end

            local icon, icon_hl = "", nil
            local ok_icons, mini_icons = pcall(require, "mini.icons")
            if ok_icons then
              icon, icon_hl = mini_icons.get("file", bufname)
            end

            local result = { " " }
            if icon ~= "" then
              table.insert(result, { icon .. " ", group = icon_hl })
            end
            table.insert(result, {
              display_path,
              gui = props.focused and "bold" or "NONE",
            })
            if vim.bo[props.buf].modified then
              table.insert(result, { " [+]", guifg = "#b58900", gui = "bold" })
            end
            table.insert(result, " ")
            return result
          end,
        })
      end
    end
  '';
}
