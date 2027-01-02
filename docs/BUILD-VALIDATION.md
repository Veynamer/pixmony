# Pixmony 构建验证

日期：2027 年 1 月 2 日。仓库：Veynamer/pixmony，分支：harmonyos。

- [第 24 次 GitHub Actions](https://github.com/Veynamer/pixmony/actions/runs/53278912410) 的 checks 和 hap 均通过。
- HAP 源码提交：`7d2b70892d2bb96e381243b62c105fb5a81c9ece`。
- 工具链沿用 HeliBoard：HarmonyOS SDK 6.1.1 (24)、Command Line Tools 6.1.1.280、Hvigor 6.24.2。
- C++23 为必需标准，禁用编译器扩展；主机核心测试、ArkTS 编译和两种原生架构编译仅在 CI 执行。
- 本地未编译；项目/资源/导入校验、7 项 Python 测试、16 项 Node 测试及 git diff --check 通过。

本次按手机上的 PiPixiv 搜索截图及 SearchPreviewScreen、TrendingItem、SearchScreen、BookmarkedTagRepository 重做搜索页。原生 Search 替代该页 Pixmony 标题；预览包含收藏标签/管理 Sheet、历史记录及真实热门标签封面网格。C++ 规划热门标签请求并解析标签、可空译名和图片地址；ArkData 按账号保存收藏标签和最近 30 条去重历史。点击标签或历史、提交关键词进入已有自动分页结果；支持长按标签收藏、结果页收藏按钮、添加/删除标签和清空历史。退出账号清除当前查询。11 项新文案覆盖 13 种语言。自动补全、用户/小说搜索及高级筛选仍待移植。

新增 C++ 热门标签路由与响应测试已在 CI 通过。Node 直接执行 SearchStore，覆盖账号隔离、重新打开、去重与历史上限、快速连续写入和 flush 失败后的恢复。第 23 次 CI 发现 SearchPage.width 与原生组件属性冲突，改为 gridWidth 后，第 24 次重新编译通过。

此前第 22 次构建已将顶部 HdsTabs 的背景与渐变遮罩设为透明，保留 ADAPTIVE 胶囊材质及底栏默认遮罩；插画/漫画切换使用 260 ms 的 SwiperController 显式动画。暗色区域和动画的实际改善尚待设备验证。

第 21 次构建已将顶部改为与底栏相同的 HdsTabs 原生悬浮栏，两处共用响应式宽度及 ADAPTIVE 材质配置；顶部为纯文字页签，请求 40 vp 高度和 48 vp 容器。用户截图确认胶囊已显示，但额外暗色区域与突兀切换需继续修复。

第 20 次构建已解除 HdsNavigation 与滚动控制器的绑定，保留显式持续模糊，针对用户报告的快速滚动时标题模糊暂时消失。未扩大图片缓存。新静态截图显示标题模糊，但不能据此确认快速滚动问题已解决。

第 19 次构建已包含单一根 if/else 路由构造器、可选路由参数和 @State NavPathStack，以及 HDS bottomBuilder 页签、标题下滚动内容和实测初始留白。用户后续截图确认书签内容、标题模糊及透明底部区域符合预期。此前的共用操作胶囊、控件淡入淡出、紧凑标签、瀑布流列宽、网页登录、自动分页、账号页、漫画推荐、全屏原图和当前页原图保存也包含在包内。

两个构建产物分别发布，均不附加外层 ZIP：

| 文件 | 大小 |
| --- | ---: |
| Pixmony-0.1.0-build24-unsigned.hap | 4,713,480 字节 |
| BUILD-INFO.txt | 511 字节 |

HAP SHA-256：

```text
f37bab78b780d42beb24fe59d70c1955a6a56549d318a905c8f3ee13b38ca88a
```

下载后已核对 BUILD-INFO.txt 的源码版本、C++23 标记和哈希；包完整性、module.json、resources.index、PANDA 字节码及 arm64-v8a/x86_64 两种 ELF 头均验证通过。HAP 格式自身是 ZIP 容器，下载文件中没有再次嵌套 HAP。

本地副本：`/home/vehans/pixmony-artifacts/run-24/`。

第 24 次构建尚未安装到设备进行视觉复核；优先检查搜索栏安全区、键盘/清空/返回、三列封面与大字体、热门标签真实加载、失败保留与下拉刷新、收藏管理面板、重启持久化及账号隔离。底栏避让、主页顶部暗色区域和动画、快速滚动模糊，以及书签、关于、作品原图查看/保存仍需回归。编译成功不等于 HarmonyOS 7 运行验证通过；HAP 未签名，安装前需签名。功能范围与剩余项见 README 和 harmony/docs/port-status.md。
