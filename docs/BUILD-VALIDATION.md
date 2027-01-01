# Pixmony 构建验证

日期：2027 年 1 月 1 日。仓库：Veynamer/pixmony，分支：harmonyos。

- [第 16 次 GitHub Actions](https://github.com/Veynamer/pixmony/actions/runs/53149701335) 的 checks 和 hap 均通过。
- HAP 源码提交：`dc3239c20ad31aadf078fd00de2367e1f0981f3d`。
- 工具链沿用 HeliBoard：HarmonyOS SDK 6.1.1 (24)、Command Line Tools 6.1.1.280、Hvigor 6.24.2。
- C++23 为必需标准，禁用编译器扩展；主机核心测试、ArkTS 编译和两种原生架构编译仅在 CI 执行。
- 本地未编译；项目/资源/导入校验、7 项 Python 测试、13 项 Node 测试及 git diff --check 通过。

本次包含详情与全屏控件的上下定位修复、瀑布流实测列宽、标题栏显式 HDS 模糊及深色主题搜索图标修复。此前的网页登录、自动分页、账号页、漫画推荐、全屏原图和当前页原图保存也包含在包内。

两个构建产物分别发布，均不附加外层 ZIP：

| 文件 | 大小 |
| --- | ---: |
| Pixmony-0.1.0-build16-unsigned.hap | 4,571,122 字节 |
| BUILD-INFO.txt | 511 字节 |

HAP SHA-256：

```text
6be24f796753246930fc965d9074e664b6482c26e0c2248bf847a87f2b4b23f0
```

下载后已核对 BUILD-INFO.txt 的源码版本、C++23 标记和哈希；包完整性、module.json、resources.index、PANDA 字节码及 arm64-v8a/x86_64 两种 ELF 头均验证通过。HAP 格式自身是 ZIP 容器，下载文件中没有再次嵌套 HAP。

本地副本：`/home/vehans/pixmony-artifacts/run-16/`。

用户 ADB 截图用于确认旧版本缺陷。第 16 次构建尚未在设备上完成视觉复核；需检查上下控件、卡片尺寸、滚动时最上方标题的模糊、深色图标以及原图查看/保存。编译成功不等于 HarmonyOS 7 运行验证通过；HAP 未签名，安装前需签名。功能范围与剩余项见 README 和 harmony/docs/port-status.md。
