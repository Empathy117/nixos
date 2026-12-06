{ pkgs, ... }:
{
  # Shell LSP 配合 shellcheck 提供静态检查诊断
  extraPackages = [
    pkgs.shellcheck
  ];

  # 行内圆点诊断（●）+ 下划线，有多个来源时自动标注来源（if_many）
  diagnostic.settings = {
    underline = true;
    update_in_insert = false;
    severity_sort = true;
    virtual_text = {
      spacing = 2;
      prefix = "●";
      source = "if_many";
    };
    signs.text.__raw = ''
      {
        [vim.diagnostic.severity.ERROR] = "●",
        [vim.diagnostic.severity.WARN] = "●",
        [vim.diagnostic.severity.INFO] = "●",
        [vim.diagnostic.severity.HINT] = "●",
      }
    '';
    float = {
      border = "rounded";
      source = "if_many";
    };
  };

  plugins = {
    # Treesitter 语法高亮、缩进与代码折叠（Nix 预构建全量语法解析器，无需运行时编译）
    treesitter = {
      enable = true;
      nixGrammars = true;
      highlight.enable = true;
      indent.enable = true;
      folding.enable = true;
    };

    # 为 Neovim 0.12 原生 vim.lsp.config 提供服务端默认定义
    lspconfig.enable = true;

    # 高性能补全菜单（附带悬浮文档说明与函数自动补全括号）
    blink-cmp = {
      enable = true;
      setupLspCapabilities = false;
      settings = {
        keymap = {
          preset = "enter";
          "<Tab>" = [
            "select_next"
            "snippet_forward"
            "fallback"
          ];
          "<S-Tab>" = [
            "select_prev"
            "snippet_backward"
            "fallback"
          ];
          "<C-k>" = [
            "show_signature"
            "hide_signature"
            "fallback"
          ];
        };
        completion = {
          accept.auto_brackets.enabled = true;
          documentation = {
            auto_show = true;
            auto_show_delay_ms = 150;
            window.border = "rounded";
          };
          menu.border = "rounded";
        };
        signature = {
          enabled = true;
          window.border = "rounded";
        };
        sources.default = [
          "lsp"
          "path"
          "snippets"
          "buffer"
        ];
      };
    };

    # 输入时自动括号/引号配对
    mini-pairs.enable = true;

    # 声明式代码格式化（Conform）
    conform-nvim = {
      enable = true;
      autoInstall.enable = true;
      settings = {
        formatters_by_ft = {
          javascript = {
            __unkeyed-1 = "prettierd";
            __unkeyed-2 = "prettier";
            stop_after_first = true;
          };
          javascriptreact = {
            __unkeyed-1 = "prettierd";
            __unkeyed-2 = "prettier";
            stop_after_first = true;
          };
          typescript = {
            __unkeyed-1 = "prettierd";
            __unkeyed-2 = "prettier";
            stop_after_first = true;
          };
          typescriptreact = {
            __unkeyed-1 = "prettierd";
            __unkeyed-2 = "prettier";
            stop_after_first = true;
          };
          json = {
            __unkeyed-1 = "prettierd";
            __unkeyed-2 = "prettier";
            stop_after_first = true;
          };
          jsonc = {
            __unkeyed-1 = "prettierd";
            __unkeyed-2 = "prettier";
            stop_after_first = true;
          };
          yaml = {
            __unkeyed-1 = "prettierd";
            __unkeyed-2 = "prettier";
            stop_after_first = true;
          };
          markdown = {
            __unkeyed-1 = "prettierd";
            __unkeyed-2 = "prettier";
            stop_after_first = true;
          };
          rust = [ "rustfmt" ];
          python = [
            "ruff_organize_imports"
            "ruff_format"
          ];
          sh = [ "shfmt" ];
          bash = [ "shfmt" ];
          zsh = [ "shfmt" ];
          c = [ "clang-format" ];
          cpp = [ "clang-format" ];
          nix = [ "nixfmt" ];
          lua = [ "stylua" ];
          toml = [ "taplo" ];
        };
        format_on_save = ''
          function(bufnr)
            if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
              return
            end
            return { timeout_ms = 1000, lsp_format = "fallback" }
          end
        '';
      };
    };
  };

  # 原生声明式 LSP 配置（开启 packageFallback：既内置开箱即用，又允许项目 devShell 版本自动优先）
  lsp = {
    inlayHints.enable = true;

    servers = {
      "*".config.capabilities.__raw = "require('blink.cmp').get_lsp_capabilities()";

      # 1. TypeScript / JavaScript
      vtsls = {
        enable = true;
        packageFallback = true;
        config.settings = {
          complete_function_calls = true;
          vtsls = {
            enableMoveToFileCodeAction = true;
            autoUseWorkspaceTsdk = true;
          };
          typescript = {
            updateImportsOnFileMove.enabled = "always";
            suggest.completeFunctionCalls = true;
            inlayHints = {
              parameterNames.enabled = "literals";
              parameterTypes.enabled = true;
              propertyDeclarationTypes.enabled = true;
              functionLikeReturnTypes.enabled = true;
              enumMemberValues.enabled = true;
            };
          };
        };
      };

      # 2. Rust
      rust_analyzer = {
        enable = true;
        packageFallback = true;
        config.settings."rust-analyzer" = {
          cargo.allFeatures = true;
          checkOnSave = true;
          check.command = "clippy";
          procMacro.enable = true;
        };
      };

      # 3. Python (Pyright 类型分析 + Ruff 极速诊断/Import 整理)
      pyright = {
        enable = true;
        packageFallback = true;
        config.settings = {
          pyright.disableOrganizeImports = true;
          python.analysis = {
            autoSearchPaths = true;
            useLibraryCodeForTypes = true;
            diagnosticMode = "openFilesOnly";
          };
        };
      };
      ruff = {
        enable = true;
        packageFallback = true;
      };

      # 4. Shell (sh / bash / zsh)
      bashls = {
        enable = true;
        packageFallback = true;
        config.filetypes = [
          "sh"
          "bash"
          "zsh"
        ];
      };

      # 5. C / C++ & CMake
      clangd = {
        enable = true;
        packageFallback = true;
        config = {
          cmd = [
            "clangd"
            "--background-index"
            "--clang-tidy"
            "--header-insertion=iwyu"
            "--completion-style=detailed"
            "--function-arg-placeholders"
            "--fallback-style=llvm"
          ];
          init_options = {
            usePlaceholders = true;
            completeUnimported = true;
            clangdFileStatus = true;
          };
        };
      };
      neocmake = {
        enable = true;
        packageFallback = true;
      };

      # 6. Nix / Lua / 常用配置格式
      nixd = {
        enable = true;
        packageFallback = true;
        config.settings.nixd.formatting.command = [ "nixfmt" ];
      };
      lua_ls = {
        enable = true;
        packageFallback = true;
        config.settings.Lua = {
          diagnostics.globals = [
            "vim"
            "Snacks"
          ];
          workspace.checkThirdParty = false;
          telemetry.enable = false;
        };
      };
      jsonls = {
        enable = true;
        packageFallback = true;
      };
      yamlls = {
        enable = true;
        packageFallback = true;
      };
      taplo = {
        enable = true;
        packageFallback = true;
      };
      marksman = {
        enable = true;
        packageFallback = true;
      };
    };

    keymaps = [
      {
        mode = "n";
        key = "gd";
        action.__raw = "function() Snacks.picker.lsp_definitions() end";
        options.desc = "Goto definition";
      }
      {
        mode = "n";
        key = "gD";
        lspBufAction = "declaration";
        options.desc = "Goto declaration";
      }
      {
        mode = "n";
        key = "gr";
        action.__raw = "function() Snacks.picker.lsp_references() end";
        options.desc = "Find references";
      }
      {
        mode = "n";
        key = "gi";
        action.__raw = "function() Snacks.picker.lsp_implementations() end";
        options.desc = "Goto implementation";
      }
      {
        mode = "n";
        key = "gy";
        action.__raw = "function() Snacks.picker.lsp_type_definitions() end";
        options.desc = "Goto type definition";
      }
      {
        mode = "n";
        key = "K";
        lspBufAction = "hover";
        options.desc = "Hover documentation";
      }
      {
        mode = [
          "n"
          "i"
        ];
        key = "<C-k>";
        lspBufAction = "signature_help";
        options.desc = "Signature help";
      }
      {
        mode = "n";
        key = "<C-j>";
        action.__raw = "function() vim.diagnostic.jump({ count = 1, float = true }) end";
        options.desc = "Jump to next diagnostic";
      }
      {
        mode = "n";
        key = "]d";
        action.__raw = "function() vim.diagnostic.jump({ count = 1, float = true }) end";
        options.desc = "Next diagnostic";
      }
      {
        mode = "n";
        key = "[d";
        action.__raw = "function() vim.diagnostic.jump({ count = -1, float = true }) end";
        options.desc = "Previous diagnostic";
      }
      {
        mode = "n";
        key = "<leader>cr";
        lspBufAction = "rename";
        options.desc = "Rename symbol";
      }
      {
        mode = [
          "n"
          "x"
        ];
        key = "<leader>ca";
        lspBufAction = "code_action";
        options.desc = "Code action";
      }
      {
        mode = "n";
        key = "<leader>uh";
        action.__raw = ''
          function()
            local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = 0 })
            vim.lsp.inlay_hint.enable(not enabled, { bufnr = 0 })
            vim.notify("Inlay hints " .. (not enabled and "enabled" or "disabled"))
          end
        '';
        options.desc = "Toggle inlay hints";
      }
    ];
  };

  # :ToggleFormatter 切换保存时自动格式化（加 ! 仅切换当前缓冲区）
  userCommands.ToggleFormatter = {
    bang = true;
    desc = "Toggle format-on-save (use ! for buffer-local toggle)";
    command.__raw = ''
      function(args)
        if args.bang then
          vim.b.disable_autoformat = not vim.b.disable_autoformat
          local state = vim.b.disable_autoformat and "disabled (buffer)" or "enabled (buffer)"
          vim.notify("Format on save " .. state)
        else
          vim.g.disable_autoformat = not vim.g.disable_autoformat
          local state = vim.g.disable_autoformat and "disabled (global)" or "enabled (global)"
          vim.notify("Format on save " .. state)
        end
      end
    '';
  };
}
