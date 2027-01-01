# HRT 血药

基于 **prism_ui**（Flutter）的 HRT 用药记录应用。Android 宿主使用 Kotlin（`MainActivity.kt`）与 Gradle Kotlin DSL 构建 APK，GitHub Actions 自动编译。

## 结构

- `packages/prism_ui/` — 完整复制自 UI 基础 `prism_ui-main`，未做删改。
- `lib/` — 应用代码：
  - 用药记录：药物 / 途径 / 剂量 / 时间 / 舌下时长 / 凝胶部位 / 贴片释放速率与佩戴时长
  - 血药浓度估算：移植自功能基础 `Transgender-HRT-Tracker` 的 E2 / T 药代动力学模型
  - 化验结果记录
  - 账号与同步：对接 Kira 账号服务器
- `server/`、`shared/`、`deploy/self-host/` — 复制自 Kira HRT Tracker 的账号服务器与自托管部署文件（GPL-3.0，见 `LICENSE`、`THIRD-PARTY-LICENSES.md`）
- `.github/workflows/android.yml` — 通过 `flutter create` 生成 Kotlin Android 工程并构建 release APK

## 账号服务器

默认地址：`https://api.kiramyao.com/hrt`（可在「账户与设置」中修改）。

登录 / 注册使用 `/auth/login`、`/auth/register`，记录通过 `/api/records` 与 `/api/records/batch` 同步。服务器端代码在 `server/`，自托管说明见 `deploy/self-host/`。

## 本地构建

```bash
flutter pub get
flutter build apk --release
```

GitHub Actions 会生成 `android/` 目录（Kotlin 宿主），并上传 `app-release.apk` 构建产物。

## 免责声明

血药浓度仅为群体药代动力学模型估算，不是化验结果，也不能作为用药依据。请以医院化验和医生意见为准。
