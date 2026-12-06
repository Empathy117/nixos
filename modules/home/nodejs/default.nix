# Node.js 开发环境模块
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.nodejs;
in
{
  imports = [
    ./packages.nix # 自动导入包配置
  ];
  options.programs.nodejs = {
    enable = lib.mkEnableOption "Node.js development environment";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.nodejs;
      description = "Node.js package to use";
    };

    packageManager = lib.mkOption {
      type = lib.types.enum [
        "npm"
        "pnpm"
        "yarn"
        "bun"
      ];
      default = "pnpm";
      description = "Package manager to use";
    };

    globalPackages = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Packages to install using npx/pnpx wrappers (on-demand)";
    };

    globalPackageBins = lib.mkOption {
      type = lib.types.listOf (
        lib.types.submodule {
          options = {
            name = lib.mkOption {
              type = lib.types.str;
              description = "Command name to expose in PATH";
            };

            package = lib.mkOption {
              type = lib.types.str;
              description = "npm package to execute with the configured package manager";
            };
          };
        }
      );
      default = [ ];
      description = "npm packages to expose using a custom command name";
    };

    installedPackages = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Packages to actually install globally (faster but takes space)";
    };

    enableCorepack = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Enable corepack for package manager version management";
    };
  };

  # 默认配置（可以在 home.nix 或其他地方覆盖）
  config = lib.mkMerge [
    # 默认启用 Node.js 环境
    {
      programs.nodejs = {
        enable = lib.mkDefault true;
        packageManager = lib.mkDefault "pnpm";
        globalPackages = lib.mkDefault [ ];
        globalPackageBins = lib.mkDefault [ ];
        installedPackages = lib.mkDefault [ ];
      };
    }

    # 实际实现
    (lib.mkIf cfg.enable (
      let
        # 根据包管理器选择执行器
        packageManagerBin =
          {
            npm = "${cfg.package}/bin/npx";
            pnpm = "${pkgs.pnpm}/bin/pnpm dlx";
            yarn = "${pkgs.yarn}/bin/yarn dlx";
            bun = "${pkgs.bun}/bin/bunx";
          }
          .${cfg.packageManager};
      in
      {
        home = {
          packages = [
            cfg.package
          ]
          ++ lib.optional (cfg.packageManager == "pnpm") pkgs.pnpm
          ++ lib.optional (cfg.packageManager == "yarn") pkgs.yarn
          ++ lib.optional (cfg.packageManager == "bun") pkgs.bun
          # 按需包：使用 npx/pnpx 包装器
          ++ (map (
            pkg:
            pkgs.writeShellScriptBin pkg ''
              exec ${packageManagerBin} ${pkg} "$@"
            ''
          ) cfg.globalPackages)
          ++ (map (
            pkg:
            pkgs.writeShellScriptBin pkg.name ''
              exec ${packageManagerBin} ${lib.escapeShellArg pkg.package} "$@"
            ''
          ) cfg.globalPackageBins)
          # 真正安装的包：从 nixpkgs 获取或构建
          ++ (map (
            pkg:
            let
              resolvedPkg = lib.attrByPath [ pkg ] null pkgs;
            in
            if resolvedPkg != null && lib.isDerivation resolvedPkg then
              resolvedPkg
            else
              # 如果 nixpkgs 里没有，创建一个简单的全局安装
              pkgs.runCommand "npm-${pkg}" { buildInputs = [ cfg.package ]; } ''
                mkdir -p $out
                export HOME=$TMPDIR
                ${packageManagerBin} install -g --prefix $out ${pkg}
              ''
          ) cfg.installedPackages);

          sessionVariables = {
            # npm 全局安装路径
            NPM_CONFIG_PREFIX = "${config.home.homeDirectory}/.npm-global";
            # pnpm 配置
            PNPM_HOME = "${config.home.homeDirectory}/.local/share/pnpm";
          };

          sessionPath = [
            "${config.home.homeDirectory}/.npm-global/bin"
            "${config.home.homeDirectory}/.local/share/pnpm"
          ];

          file = {
            # npm 配置
            ".npmrc" = lib.mkIf (cfg.packageManager == "npm") {
              text = ''
                prefix=${config.home.homeDirectory}/.npm-global
              '';
            };

            # pnpm 配置
            ".config/pnpm/rc" = lib.mkIf (cfg.packageManager == "pnpm") {
              text = ''
                store-dir=${config.home.homeDirectory}/.local/share/pnpm/store
              '';
            };
          };

          # 启用 corepack
          activation.enableCorepack = lib.mkIf cfg.enableCorepack (
            lib.hm.dag.entryAfter [ "writeBoundary" ] ''
              if [ -f "${cfg.package}/bin/corepack" ]; then
                $DRY_RUN_CMD ${cfg.package}/bin/corepack enable 2>/dev/null || true
                fi
            ''
          );
        };
      }
    ))
  ];
}
