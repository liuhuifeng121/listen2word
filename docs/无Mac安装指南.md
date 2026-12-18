# 无 Mac 安装指南（Windows 电脑 → iPhone）

> 适用：只有 Windows 电脑，想把「听写 Lite」装到 iPhone 上。
> 原理：GitHub Actions 提供免费的云端 Mac 帮你编译出 IPA；签名和安装用 Windows 工具 Sideloadly 完成。
> 需要的东西：① GitHub 账号（免费）② Windows 电脑 + iPhone 数据线 ③ 你的 Apple ID（免费个人账号即可）。

---

## 阶段一：把代码传到 GitHub，云端编译出 IPA（约 15 分钟）

### 1. 注册并新建仓库
1. 注册/登录 [github.com](https://github.com)；
2. 右上角 **+** → **New repository** → 名称填 `listen2word`；
3. **必须选 Public（公开）**——私有仓库使用云端 Mac 不在免费额度内；
4. 不要勾选 README 初始化，点 **Create repository**。

### 2. 上传工程代码
推荐装 [Git for Windows](https://git-scm.com/download/win)，然后在 `D:\codeProgram\AI\listen2word` 目录打开终端执行（把 `你的用户名` 换成自己的）：

```bash
git init
git add .
git commit -m "init listen2word"
git branch -M main
git remote add origin https://github.com/你的用户名/listen2word.git
git push -u origin main
```

> 提示：首次 push 会弹登录窗口，按提示授权即可。
> 注意不要把 `.workbuddy/` 之类无关目录传上去，也可以在根目录加一个 `.gitignore` 写入 `.workbuddy/`。

### 3. 触发云端编译
1. 打开你的仓库页面 → 顶部 **Actions** 标签 → 首次会提示启用，点 **I understand, enable**；
2. 左侧选 **Build iOS IPA (unsigned)** → 右侧 **Run workflow** → **Run workflow**；
3. 等待 5~10 分钟，构建完成后点进该次运行，在底部 **Artifacts** 下载 `Listen2Word-ipa`；
4. 解压得到 **Listen2Word-unsigned.ipa**——这就是 App 安装包。

工程里已写好编译配置文件 `.github/workflows/build-ios.yml`，无需改任何东西。

---

## 阶段二：Windows 上签名并安装到 iPhone（约 10 分钟）

### 1. 准备两个软件
1. 下载安装 [Sideloadly](https://sideloadly.io)（Windows 版，免安装版也有）；
2. 让 Windows 能识别 iPhone：从 [Apple 官网](https://www.apple.com.cn/itunes/download/) 安装 iTunes，
   或在微软商店安装 **Apple Devices** 应用（任选其一，装完重启电脑一次更稳）。

### 2. 准备 Apple 专用密码（如果 Apple ID 开了双重认证，几乎都开了）
1. 打开 [appleid.apple.com](https://appleid.apple.com) 登录；
2. **登录与安全** → **App 专用密码** → 生成一个（如 `sideloadly`）；
3. 复制这串密码（格式如 `abcd-efgh-ijkl-mnop`），下一步用。**这是唯一需要用到 Apple ID 密码的地方，建议使用 App 专用密码而非主密码。**

### 3. 签名安装
1. iPhone 用**数据线**连电脑，手机上点 **信任此电脑**；
2. 打开 Sideloadly：
   - **IPA** 处拖入 `Listen2Word-unsigned.ipa`；
   - **Apple ID** 处填你的 Apple ID 邮箱；
   - 勾选/输入上一步的 App 专用密码；
   - 其他选项保持默认（不要改 Bundle ID）；
3. 点 **Start**，等 1~2 分钟，直到窗口提示 Done/Succeed；
4. 手机上：**设置 → 通用 → VPN与设备管理** → 点你的 Apple ID 那一项 → **信任**；
5. 回到桌面，「听写 Lite」图标出现，直接打开使用（首次启动会请求麦克风和语音识别权限，请允许）。

### 4. 验证
打开 App → 权限卡显示"已就绪" → 选场景点**开始转写** → 说句话，看逐字稿是否实时出现。

---

## 阶段三：7 天续签与免费账号限制（必读）

| 项目 | 免费个人 Apple ID | 付费开发者账号（$99/年） |
|---|---|---|
| 签名有效期 | **7 天**，过期 App 闪退 | 1 年 |
| 同时自签 App 数 | 3 个 | 无限制 |
| 续签方式 | 重新插电脑，Sideloadly 对同一 App 再点一次 Start（**Bundle ID 不变，数据不丢**） | 同左 |

- 续签不用每次折腾：IPA 文件保留在电脑里，到期前插线重签一次即可（1 分钟）。
- 想省掉插线：可用 AltStore（Windows 装 AltServer）+ SideStore（手机端），配对一次后可在手机上自动续签——进阶玩法，首次仍需电脑。
- **不推荐**第三方企业证书签名服务（Esign/Scarlet 等"在线签"）：证书随时失效、无法保证隐私，与"对话转写"这种敏感场景不匹配。

---

## 路线 B：Codemagic 云编译（GitHub Actions 被风控时的替代方案）

> 背景说明：新注册/低活跃的 GitHub 账号，其 Actions 作业可能被滥用检测自动拦截
> （表现为所有 workflow 无论 ubuntu 还是 macOS 都在启动 1 秒内 conclusion=cancelled，
> 无任何日志）。官方解决方式是给 GitHub 支持提交工单；等不及就用 Codemagic。

1. 打开 [codemagic.io](https://codemagic.io)，点 **Sign up with GitHub**（直接用 GitHub 账号登录）；
2. 授权后进入 Applications → **Add application** → 选 `listen2word` 仓库 → 项目类型选 **SwiftUI / iOS**；
3. Workflow 选择配置文件里的 **listen2word-build**（已由 `codemagic.yaml` 定义好）；
4. 点 **Start build**，等待约 10~15 分钟；
5. 构建完成后在该次构建的 **Artifacts** 里下载 `Listen2Word-unsigned.ipa`；
6. 之后与路线 A 相同：Sideloadly 签名 → 安装 → 信任。

> 注意：Codemagic 免费额度为每月 500 分钟（macOS 云机），本工程单次构建约消耗 10~15 分钟，
> 完全够用。首次使用记得把 `codemagic.yaml` 里的 `your-email@example.com` 改成自己的邮箱以接收构建通知。

---

## 完全不想碰编译？其他路线对比

| 路线 | 成本 | 说明 |
|---|---|---|
| 本文路线（GitHub Actions + Sideloadly） | 免费 | 一次配置，之后重编译只需点一次 Run |
| 远程借 Mac | 免费~低 | 朋友的 Mac 装 ToDesk/向日葵，你远程操作 Xcode（需把工程发过去） |
| 租云 Mac | ~$20-50/月 | MacinCloud、MacStadium，可完整开发调试，适合长期迭代 |
| 买 Mac mini | — | 长期最省心，二手 M1 也够用 |

> 注意：无论哪条路线，**修改 Swift 代码后都要重新编译**。用本文路线时改完代码 → git push → Actions 里再点一次 Run workflow → 下载新 IPA → Sideloadly 重签。
