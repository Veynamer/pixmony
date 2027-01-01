# Pixmony 构建验证

日期：2027 年 1 月 1 日。仓库：Veynamer/pixmony，分支：harmonyos。

- [第 22 次 GitHub Actions](https://github.com/Veynamer/pixmony/actions/runs/53160904100) 的 checks 和 hap 均通过。
- HAP 源码提交：`60f56737e22d12c7410b539eb0ec8ab092cf62ee`。
- 工具链沿用 HeliBoard：HarmonyOS SDK 6.1.1 (24)、Command Line Tools 6.1.1.280、Hvigor 6.24.2。
- C++23 为必需标准，禁用编译器扩展；主机核心测试、ArkTS 编译和两种原生架构编译仅在 CI 执行。
- 本地未编译；项目/资源/导入校验、7 项 Python 测试、13 项 Node 测试及 git diff --check 通过。

本次针对第 21 次构建设备截图中的顶部整块暗色区域，将顶部 HdsTabs 的背景与渐变遮罩设为透明，保留 ADAPTIVE 胶囊材质及底栏默认遮罩。插画/漫画切换改为 SwiperController.changeIndex(index, true) 显式动画，使用 260 ms、Curve.EaseInOut，不再通过变化的 index 直接切页；HdsTabs 也显式设置 260 ms 动画时长。点击、手势与页签选择保持同步，重复选择不重复发起动画。暗色区域和动画的实际改善尚待设备验证。

第 21 次构建已将顶部改为与底栏相同的 HdsTabs 原生悬浮栏，两处共用响应式宽度及 ADAPTIVE 材质配置；顶部为纯文字页签，请求 40 vp 高度和 48 vp 容器。用户截图确认胶囊已显示，但额外暗色区域与突兀切换需继续修复。

第 20 次构建已解除 HdsNavigation 与滚动控制器的绑定，保留显式持续模糊，针对用户报告的快速滚动时标题模糊暂时消失。未扩大图片缓存。新静态截图显示标题模糊，但不能据此确认快速滚动问题已解决。

第 19 次构建已包含单一根 if/else 路由构造器、可选路由参数和 @State NavPathStack，以及 HDS bottomBuilder 页签、标题下滚动内容和实测初始留白。用户后续截图确认书签内容、标题模糊及透明底部区域符合预期。此前的共用操作胶囊、控件淡入淡出、紧凑标签、瀑布流列宽、网页登录、自动分页、账号页、漫画推荐、全屏原图和当前页原图保存也包含在包内。

两个构建产物分别发布，均不附加外层 ZIP：

| 文件 | 大小 |
| --- | ---: |
| Pixmony-0.1.0-build22-unsigned.hap | 4,587,195 字节 |
| BUILD-INFO.txt | 511 字节 |

HAP SHA-256：

```text
1ebe627a91ac7ddbd289540b2706e122d6a4b4f2ed76ad60a65de93208ef64fe
```

下载后已核对 BUILD-INFO.txt 的源码版本、C++23 标记和哈希；包完整性、module.json、resources.index、PANDA 字节码及 arm64-v8a/x86_64 两种 ELF 头均验证通过。HAP 格式自身是 ZIP 容器，下载文件中没有再次嵌套 HAP。

本地副本：`/home/vehans/pixmony-artifacts/run-22/`。

第 22 次构建尚未安装到设备进行视觉复核；优先检查顶部胶囊周围暗色区域、点击切换和快速反向切换的动画、横向手势及取消后的选中态，以及快速惯性滚动时标题模糊是否持续。底栏、书签、关于页、其他页面的进入/返回、初始安全留白、共用操作胶囊、导航淡入淡出、标签密度和原图查看/保存也需复核。编译成功不等于 HarmonyOS 7 运行验证通过；HAP 未签名，安装前需签名。功能范围与剩余项见 README 和 harmony/docs/port-status.md。
