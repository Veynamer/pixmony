# Pixmony 构建验证

日期：2027 年 1 月 1 日。仓库：Veynamer/pixmony，分支：harmonyos。

- [第 20 次 GitHub Actions](https://github.com/Veynamer/pixmony/actions/runs/53155248798) 的 checks 和 hap 均通过。
- HAP 源码提交：`5f58480d9c55e35c110185e3f124b58a54454c0a`。
- 工具链沿用 HeliBoard：HarmonyOS SDK 6.1.1 (24)、Command Line Tools 6.1.1.280、Hvigor 6.24.2。
- C++23 为必需标准，禁用编译器扩展；主机核心测试、ArkTS 编译和两种原生架构编译仅在 CI 执行。
- 本地未编译；项目/资源/导入校验、7 项 Python 测试、13 项 Node 测试及 git diff --check 通过。

本次将主页插画/漫画页签改为居中的原生 Tabs 玻璃胶囊，高度 40 vp；解除 HdsNavigation 与滚动控制器的绑定，保留显式持续模糊，针对用户报告的快速滚动时标题模糊暂时消失。未扩大图片缓存。效果是否持续仍需在设备上验证，编译通过不能确认已修复闪烁。

第 19 次构建已包含单一根 if/else 路由构造器、可选路由参数和 @State NavPathStack，以及 HDS bottomBuilder 页签、标题下滚动内容和实测初始留白。用户后续截图确认书签内容、标题模糊及透明底部区域符合预期。此前的共用操作胶囊、控件淡入淡出、紧凑标签、瀑布流列宽、网页登录、自动分页、账号页、漫画推荐、全屏原图和当前页原图保存也包含在包内。

两个构建产物分别发布，均不附加外层 ZIP：

| 文件 | 大小 |
| --- | ---: |
| Pixmony-0.1.0-build20-unsigned.hap | 4,586,393 字节 |
| BUILD-INFO.txt | 511 字节 |

HAP SHA-256：

```text
c2b8f85f8217f6878bf6338bca36b820e5c19e47c385f9806434a8b72ea44437
```

下载后已核对 BUILD-INFO.txt 的源码版本、C++23 标记和哈希；包完整性、module.json、resources.index、PANDA 字节码及 arm64-v8a/x86_64 两种 ELF 头均验证通过。HAP 格式自身是 ZIP 容器，下载文件中没有再次嵌套 HAP。

本地副本：`/home/vehans/pixmony-artifacts/run-20/`。

第 20 次构建尚未安装到设备进行视觉复核；优先检查快速惯性滚动时 Pixmony 标题和页签的模糊是否持续、胶囊宽度与字号适配、点击和横向切换，以及书签外观回归。关于页、其他页面的进入/返回、初始安全留白、共用操作胶囊、导航淡入淡出、标签密度和原图查看/保存也需复核。编译成功不等于 HarmonyOS 7 运行验证通过；HAP 未签名，安装前需签名。功能范围与剩余项见 README 和 harmony/docs/port-status.md。
