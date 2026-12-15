# 废土防线 · 荒漠前哨站

使用 Godot 4.7.2 打开本目录 project.godot。仓库根目录是旧版 Godot 3.2.3 工程。旧版的 yield、KinematicBody2D 和自动加载无法直接在 4.x 运行。新版沿用定点建造与波次结构，独立重写战斗和绘制。基线 275bf29，1759 个跟踪文件，git fsck 通过，无子模块。旧版五个自动加载与素材不参与新版打包。

横屏 1280×720 等比缩放。点加号再选塔，点已有塔可升级至三级或回收七成。佣兵自动驻扎在最近路段，可拦截普通敌人。电磁减速配合迫击炮清群。点地面移动蓝星英雄。选空袭或援军后点地图，再点技能可取消。手动开启每波，右上角可切换三倍速或暂停。第十五波巨兽漏过立即失败。单局离线，无联网或存档依赖。

## 验证与构建

在此目录执行，先安装相同版本导出模板，配置 Java、Android SDK 和调试签名。

```sh
godot --headless --import
godot --headless --quit-after 5
godot --headless -s tests.gd
godot --headless --export-debug Android Outpost.apk
apksigner verify --verbose Outpost.apk
```

test-results.log 记录固定 0.04 秒步长的模拟测试。覆盖触控事件处理、升级回收、英雄、技能、暂停、失守、驻兵和全波次。模拟策略无损通关，难度仍需真人试玩。沙箱限制编辑器 TCP 监听与 adb，未做设备安装、画面和性能验收。调试签名仅供测试。

代码及原创程序绘图、图标按 GPLv3 提供，见 GPL.txt。中文字体为 Noto Sans CJK SC 子集，见 FONT-LICENSE.txt。引擎许可见 Godot.txt。
