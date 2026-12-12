# Lab4-2024112758 — GitHub Actions CI 实践

哈尔滨工业大学《开源软件开发实践》Lab4（开源软件开发中的 DevOps）。

本仓库是实验 2.1（GitHub Actions CI 实践）与实验 2.3（Jenkins DevOps CI 实践）共用的 Maven 项目仓库。

## 一、项目来源

按实验手册要求，本项目把 **Lab2 中 Debug 后（已修复）的程序** 与 **自己编写的单元测试文件**
原样迁移到 Maven 标准目录结构中，未删除任何测试用例、未修改任何测试预期：

| 迁移前（Lab2） | 迁移后（本项目） |
|---|---|
| `Lab2-2024112758/code/OSSD26-Lab2-2024112758/Solution3.java` | `src/main/java/edu/hit/ossd/lab4/Solution3.java` |
| `Lab2-2024112758/code/OSSD26-Lab2-2024112758/L2024112758_3_Test.java` | `src/test/java/edu/hit/ossd/lab4/L2024112758_3_Test.java` |

迁移时只做了 Maven 化所必需的改动：为两个文件补上 `package edu.hit.ossd.lab4;`，并把文件放到与包名一致的目录下；
所有 import 由 Maven 依赖（JUnit 5 Jupiter）解析。**测试断言、测试方法、用例数量全部保持原样（24 个用例）。**

题目：第 3 题「最大整除子集」。Lab2 中已经修复 6 处缺陷（数组长度少算 1、`maxVal` 误用下标、
内层循环漏掉 `j = 0`、`maxVal` 记录下标而非元素值、缺少空数组保护、缺少 `null` 保护），
并在实验内容 2 的互相评审中采纳了评审人（2024113258 孙戴琛）的建议，改为在数组副本上排序以消除副作用。

## 二、目录结构

```text
.
├── pom.xml
├── src/
│   ├── main/java/edu/hit/ossd/lab4/Solution3.java          # 被测程序（Lab2 修复后版本）
│   └── test/java/edu/hit/ossd/lab4/L2024112758_3_Test.java # 单元测试（JUnit 5，24 个用例）
├── .github/workflows/tests.yml                             # GitHub Actions CI workflow
└── README.md
```

## 三、本地运行

```powershell
mvn clean test
```

预期：`Tests run: 24, Failures: 0, Errors: 0, Skipped: 0`，报告位于 `target/surefire-reports/`。

## 四、GitHub Actions 工作流

`.github/workflows/tests.yml` 在每次 `push` 时触发，依次执行：检出代码 → 安装 JDK 17（temurin）→
缓存 `~/.m2/repository` → `mvn -B test --file pom.xml`。所用 Action 版本与实验手册一致
（`actions/checkout@v5`、`actions/setup-java@v5`、`actions/cache@v5`）。

## 五、Jenkins DevOps CI（实验 2.3）

Jenkins（Freestyle Project `Lab4-Jenkins-CI`）与本仓库共用同一个 Maven 项目：

```text
GitHub dev 分支
      ↓  Poll SCM  H/3 * * * *
Jenkins 拉取 dev（Source Code Management → Git，SSH 地址 + SSH 私钥凭据）
      ↓
Build Step 1：mvn -B test      （测试失败 → 构建失败，后续步骤不执行）
      ↓
Build Step 2：jenkins/create-pr.cmd
      ↓  gh pr create（GH_TOKEN 由 Jenkins Credentials Binding 注入）
GitHub 上出现 dev → main 的 Pull Request
```

- 分支约定：`main` 为目标分支，`dev` 为开发分支与 PR 来源；
- 认证：SSH 私钥以 *SSH Username with private key* 凭据保存在 Jenkins 中；
  GitHub Personal Access Token 以 *Secret text* 凭据保存，构建时绑定到 `GH_TOKEN`，
  仓库中不出现任何明文凭据；
- `jenkins/create-pr.cmd` 会先查询是否已存在 `dev → main` 的开放 PR，
  已存在则输出编号并正常结束，避免 Poll SCM 反复触发时重复建 PR。

