# StudyDeck

一款离线运行的 Windows 学习计时器。把科目放进游戏库，开始专注后可以把鱼塘置顶在桌边。结束学习，查看本次结算，用积累的时分装饰鱼塘或派出远征队。

## 从一次学习开始

1. 在学习库创建科目，设置封面和常用资源，点击开始学习。
2. 进入全屏专注，或在其他窗口学习。结束后，个人主页会显示学习记录、热力图与科目进度。
3. 在任务面板领取经验，推进月度通行证。打开赛季衣橱，搭配头像框、主页背景、计时器和学习库主题。

可选的 ACM 面板读取 PigPigMe 导出的本地 training.json。无需提供平台密码。游戏厅还包含余烬远征、星轨补给站和藏品汰换。
https://github.com/XTianQAQ/PigPigMe-public

## 从源码运行

当前公开版本为 Windows x64 源码。开发环境使用 Windows 11、Flutter 3.50.3、Dart 3.14.3 和 Visual Studio 2022（安装使用 C++ 的桌面开发工作负载）。首次获取依赖需要联网。

在 PowerShell 中执行

~~~powershell
git clone https://github.com/GrayCrab/StudyDeck.git
cd StudyDeck
flutter pub get
flutter run -d windows
~~~

## 检查与构建

~~~powershell
flutter analyze --no-pub
flutter test --no-pub
flutter build windows --release --no-pub
~~~

在 build/windows/x64/runner/Release 中运行 study_deck.exe。移动程序时保留整个目录。

## 数据与隐私

应用离线运行，无遥测。重叠学习区间只计算一次，结束记录才发放时分。学习备份不包含本机资源路径、任务领取、赛季经验、装备偏好和未开启的箱子。请勿将个人备份或训练文件提交到仓库。

## 许可

项目原创代码使用 [MIT 许可证](LICENSE)。第三方依赖遵循各自的许可证。

## Windows 环境提示

建议将 Flutter SDK 和项目放在纯英文路径下。如果获取插件时出现符号链接权限错误，请在 Windows 设置中启用开发人员模式后重试。
