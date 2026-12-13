# zv-shkit

POSIX shell kit — 一组单文件、零依赖、BSD 风格的 shell 小工具。

## 安装

    ./install.sh                    # 装到 ~/.local
    ./install.sh -f ~/.profile      # 同时追加 PATH + source 段
    ./install.sh -u                 # 卸载

## 命令

| 命令 | 说明 |
|---|---|
| `extract` | 通用解压器，自动创建子目录，支持 tar/zip/7z/rar/gz/xz/zst 等 |
| `bak` | 带日期备份：`bak <file>...` → `<name>.bak.YYYYMMDD[.N]` |
| `port` | 查 TCP 端口占用：`port 8080` |
| `swap` | 交换两个文件名：`swap a b` |
| `trash` | 移到 FreeDesktop 回收站：`trash <file>...` |

## 约定

- `#!/bin/sh` + `set -u`，不依赖 bash/zsh 扩展
- 只用 `printf`，错误走 `>&2`，前缀为命令名
- 变量加 `_<cmd>_` 前缀代替 `local`
- 文件头 `@brief` 由 nvim 模板生成，下方手写 `Usage:`
- `shellcheck -s sh bin/*` 全绿

## 测试

    tests/run.sh

依赖：`tar`, `date`, `cat` 等 **POSIX 必备** 工具
