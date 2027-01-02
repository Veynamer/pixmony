# Pixmony 构建验证

日期：2027 年 1 月 2 日。仓库：Veynamer/pixmony，分支：harmonyos。

[第 47 次 GitHub Actions](https://github.com/Veynamer/pixmony/actions/runs/53306069515) 的 checks 与 hap 全部通过，HAP 源码提交为 f1fb5a49683c3fa683efb108f5a1263092ae56f0。

工具链沿用 HeliBoard：HarmonyOS SDK 6.1.1 (24)、Command Line Tools 6.1.1.280、Hvigor 6.24.2。C++23 为必需标准，禁用编译器扩展。目标 HarmonyOS 7 的运行与视觉验证仍待完成；编译通过不代表设备兼容性已确认。

## 此次修订

用户手机当前“Приложения и службы”设置页截图显示，标题下为宽胶囊及等权文字项，中性选中背景。本次将主页和搜索结果的顶部切换统一为 ArkUI 官方 TabSegmentButtonV2，使用系统选中颜色与 COMPONENT_REGULAR 背景模糊；保留原 HDS 标题模糊、实测顶部避让、现有 Swiper 动画/手势同步和底部 HDS 栏。组件封装见 NativeTopTabs；API、尺寸适配与参考截图说明见 harmony/docs/native-ui.md。

ArkTS 编译、双架构原生库和包校验已由第 47 次 CI 完成。下载后的 HAP 再次通过 CRC、必需文件、PANDA、ELF 架构及 BUILD-INFO 源码/哈希检查。本地没有运行编译器。尚未安装最终包进行同屏视觉验证。

## 保留的账号页修订

读取用户当前账号页截图（pixmony-artifacts/screenshots/account-style-before.png），将账号页统一为已采用的 HarmonyOS 设置风格。紧凑身份卡使用 56 vp 头像、系统 headline8 姓名字号与 ID，姓名自然换行；等权统计按钮分别打开本人资料和现有关注列表。入口复用 SettingsRow/SettingIcon 的 32 vp 彩色系统图标、48 vp 最小行高、文字起点分隔线及原生点击反馈。退出采用独立警告色动作行，进行中原位显示进度并禁止重复点击。

ListItemGroup/ListItem 均使用 CARD，显式适配高度与内边距；组外边距 16 vp、组间距 12 vp，移除 List 重复横向留白。保留现有顶部实测偏移、尾部 96 vp 避让与边界外绘制，使 HDS 标题及玻璃底栏沿用既有实现。未新增本地编译、外部依赖或网络接口。新增关注入口直接复用 userFollowing 集合路由。

## 保留的设置修订

读取手机中的四张 HarmonyOS 设置参考图（Screenshot_20270102-152719、152722、152740、152746），按图更新设置主列表和二级参数：彩色圆形系统图标、圆角卡片、文字起点分隔线、紧凑且自适应的行高、右侧数值、透明 Select 按钮与原生模糊菜单。说明位于卡片外，危险操作使用系统警告色。保留 HDS 模糊标题，主标题使用 TITLE_ML。参考来源与官方 API 见 [原生界面说明](../harmony/docs/native-ui.md)。

行高采用 CARD 的 48 vp 最小值，Select 使用原生 SMALL 尺寸，保留大字和换行时的自适应高度。

用户当前 Pixmony 截图显示语言值被截为“По …”，箭头前仍有空白。修订为 Select 显式 48% 行宽及 API 20 的 TextModifier，让文本占满箭头前可用区域、末端对齐并最多三行自然换行，不缩小字体。第 45 次已通过全部构建；截图记录了修订前问题，最终包仍待同屏复核。

二级页面共 56 个参数保持原有顺序、键和持久化语义；主页面语言设置保留。分组与说明只在进入页面时构造，保留稳定目录和 Preferences 内存快照，不引入滚动时同步资源或存储读取。

第 41 次 CI 发现分组边界对象字面量不符合 ArkTS 约束，以及 ClickEvent 不含 stopPropagation；改用显式 string[] 和 Toggle 独立单击识别，第 42 次已通过全部构建。未拦截用于列表滚动的 onTouch 事件。

## 验证范围

- 本地仅执行通用检查，没有运行 CMake、Hvigor、Gradle 或 SDK 编译器。
- 项目结构、资源、导入与 SDK 配置检查、7 项 Python 测试、31 项 Node 测试及 git diff --check 全部通过。
- 临时直接执行实际设置目录和分组模块，确认 56 个二级参数无丢失、无重复、顺序不变，原有说明仍可见；临时文件已删除。
- CI 完成 C++ 核心测试、ArkTS 编译及 arm64-v8a/x86_64 两种原生架构构建。
- 下载后的包通过 ZIP CRC、必需文件、PANDA 字节码、两种 ELF 架构及 BUILD-INFO 源码/哈希复核。

## 构建产物

两个产物独立发布，不增加外层 ZIP。HAP 本身仍是标准 ZIP 格式安装容器。

| 文件 | 大小 |
| --- | ---: |
| Pixmony-0.1.0-build47-unsigned.hap | 6,394,855 字节 |
| BUILD-INFO.txt | 511 字节 |

HAP SHA-256：

    abb61c5cd298ccd00e30ce4874876f6a060e4a692f93396137c567dd10e27943

本地副本：/home/vehans/pixmony-artifacts/run-47/。

## 待设备确认

已读取四张设置参考图及用户当前 Pixmony 页面截图，后者确认了语言值异常截断。已另行读取账号页修订前截图。最终第 47 次 HAP 尚未安装同屏复核。优先检查主页/搜索的顶部胶囊宽度、中性选中块、深浅色、大字、点击与手势切换、快速反向切换、内容滚动后的背景模糊和底部栏，再检查账号页长姓名与 ID、未登录入口、资料与关注数量按钮、书签/关注动态/我的作品、设置/关于、滚动到退出及其确认/进行中/失败重试。并回归设置首屏、各二级分组、长标题/大字换行、深浅色、标题模糊、Select 菜单、开关整行与独立点击，以及快速滚动和返回导航。先前用户报告的响应延迟已在第 40 次采用目录/内存快照缓存与精确变更通知修订，但尚不能据此声称设备帧率问题已解决。

原图保存队列、Ugoira GIF/ZIP、账号与备份、隐私/历史/搜索/阅读/AI 参数，以及此前作者页、搜索和玻璃导航修订均包含在本包内。完整移植范围与剩余项见 [移植状态](../harmony/docs/port-status.md)。HAP 为未签名调试包，安装前需签名。
