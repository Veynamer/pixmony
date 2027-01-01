# Pixmony 构建验证

日期：2027 年 1 月 1 日。仓库：Veynamer/pixmony，分支：harmonyos。

- [第 19 次 GitHub Actions](https://github.com/Veynamer/pixmony/actions/runs/53153583091) 的 checks 和 hap 均通过。
- HAP 源码提交：`7b44d829b372fac93a1a6fa230b4f2001390acf2`。
- 工具链沿用 HeliBoard：HarmonyOS SDK 6.1.1 (24)、Command Line Tools 6.1.1.280、Hvigor 6.24.2。
- C++23 为必需标准，禁用编译器扩展；主机核心测试、ArkTS 编译和两种原生架构编译仅在 CI 执行。
- 本地未编译；项目/资源/导入校验、7 项 Python 测试、13 项 Node 测试及 git diff --check 通过。

本次将 navDestination 改为单一根 if/else 构造器，允许无参数页面，并以 @State 管理 NavPathStack，针对书签及关于页空白问题。主页页签迁入 HDS bottomBuilder；滚动内容延伸至标题下方，初始留白按标题和内容实测坐标计算，避免此前标题后方没有内容可供模糊的问题。此前的共用操作胶囊、控件淡入淡出、紧凑标签、瀑布流列宽、网页登录、自动分页、账号页、漫画推荐、全屏原图和当前页原图保存也包含在包内。第 18 次 CI 检查发现 TabContent 不能直接包含 Blank，已改为 Column，第 19 次重新编译通过。

两个构建产物分别发布，均不附加外层 ZIP：

| 文件 | 大小 |
| --- | ---: |
| Pixmony-0.1.0-build19-unsigned.hap | 4,585,007 字节 |
| BUILD-INFO.txt | 511 字节 |

HAP SHA-256：

```text
72d347005937c72631731a82d5d9dae18d7d8f5f6901a82075435324b03f3e04
```

下载后已核对 BUILD-INFO.txt 的源码版本、C++23 标记和哈希；包完整性、module.json、resources.index、PANDA 字节码及 arm64-v8a/x86_64 两种 ELF 头均验证通过。HAP 格式自身是 ZIP 容器，下载文件中没有再次嵌套 HAP。

本地副本：`/home/vehans/pixmony-artifacts/run-19/`。

用户 ADB 截图用于确认旧版本缺陷。第 19 次构建尚未在设备上完成视觉复核；优先检查书签和关于页是否显示内容、所有页面的进入/返回、滚动时 Pixmony 标题背景模糊、初始安全留白、插画/漫画页签点击和横向切换。共用胶囊、导航淡入淡出、标签密度和原图查看/保存也需复核。编译成功不等于 HarmonyOS 7 运行验证通过；HAP 未签名，安装前需签名。功能范围与剩余项见 README 和 harmony/docs/port-status.md。
