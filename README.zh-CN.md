[English](./README.md)

# trash.sh

把文件、目录和软链接移入独立的回收目录，需要时再恢复。支持 macOS 和 Linux，依赖 Bash 3.2 或更高版本及系统常用命令。

**从 1.2.0 或更早版本升级时请注意**，新数据保存在 `~/.trash-sh`。在不区分大小写的 macOS 卷上，旧目录 `~/.trash` 可能就是 Finder 废纸篓 `~/.Trash`。新版不会自动迁移或清空旧目录。请在 Finder 中或手动恢复旧文件，避免用旧脚本清空共享目录。

## 安装 v1.2.1

从[正式发布页](https://github.com/qqAys/trash.sh/releases/tag/v1.2.1)下载脚本，或者使用以下命令安装指定版本。安装前请检查是否已经有同名命令或别名。

```bash
mkdir -p "$HOME/.local/bin"
curl -fL https://raw.githubusercontent.com/qqAys/trash.sh/v1.2.1/trash.sh -o "$HOME/.local/bin/trash.sh" &&
  chmod +x "$HOME/.local/bin/trash.sh"
alias trash='"$HOME/.local/bin/trash.sh"'
trash --version
```

要长期使用，将上面的 alias 一行加入 `~/.bashrc` 或 `~/.zshrc`。如果以前把 `rm` 指向了该脚本，请移除旧别名，**保留独立的 `trash` 命令**。这里的 `-r` 代表恢复，`-c` 代表永久清空，不支持 `rm -rf` 语义。

## 移入与恢复

```bash
trash --dry-run "会议 记录.txt" project/
trash "会议 记录.txt" project/
trash -- -filename
trash --list
trash --restore "会议 记录.txt"
trash --restore-id 20270102T083015Z-000001-R7pk9wZ2
```

- 使用 `-n` 或 `--dry-run` 预览，不创建回收目录。实际移动前输入 `y` 确认。文件名以短横线开头时，在文件名前加 `--`。
- `-l` 或 `--list` 显示每条记录的编号、占用空间和原路径。请把示例编号换成列表中的实际编号。每条记录独立保存，`item` 存放原内容，`origin` 保存以 NUL 结尾的原路径。
- `-r 文件名` 或 `--restore 文件名` 精确匹配基础文件名，恢复最新一条到原目录。重名时可用 `--restore-id 编号` 指定记录。原目录缺失时请先重建。目标已有文件、目录或软链接时，请先移走冲突项。
- 没有匹配的顶层记录时，如果已移入的目录中只有一个同名子项，确认后可将该子项单独取到当前目录。多项同名时会停止。需要完整目录时，请按目录编号恢复。
- `-c` 或 `--clear` 确认后永久删除列出的记录。发现无法识别的条目时可能停止清空。请先检查目录并备份重要数据，再手动处理。
- 用 `--help` 查看选项。命令返回非零时请核对实际结果，部分操作失败后重新查看列表。重要文件仍需备份，跨文件系统移动时尤其如此。

## 参与贡献

查看[贡献指南](./CONTRIBUTING.md)、[更新记录](./CHANGELOG.md)和 [MIT 许可证](./LICENSE)。
