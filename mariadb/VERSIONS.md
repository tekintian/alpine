# MariaDB 版本对应表
# 记录 Alpine 版本与 MariaDB 版本的对应关系
# 自动生成，请勿手动编辑
# @author tekintian <tekintian@gmail.com>
# @generated 2026-04-23
#
# 重要说明：
# - Alpine Linux 中只有 mariadb 包，没有 mysql 包
# - MariaDB 版本由 Alpine 版本决定

## 格式说明
Alpine版本 | 数据库类型 | 版本 | 标签示例 | 状态 | 更新时间

---


### Alpine 3.12

| 数据库 | 版本 | 标签示例 | 状态 | 更新时间 |
|--------|------|----------|------|----------|
| MariaDB | 10.4.25 | `tekintian/mariadb:10.4.25-alpine3.12` | ⚠️ 维护 | 2026-04-23 |


### Alpine 3.13

| 数据库 | 版本 | 标签示例 | 状态 | 更新时间 |
|--------|------|----------|------|----------|
| MariaDB | 10.5.17 | `tekintian/mariadb:10.5.17-alpine3.13` | ⚠️ 维护 | 2026-04-23 |


### Alpine 3.14

| 数据库 | 版本 | 标签示例 | 状态 | 更新时间 |
|--------|------|----------|------|----------|
| MariaDB | 10.5.19 | `tekintian/mariadb:10.5.19-alpine3.14` | ⚠️ 维护 | 2026-04-23 |


### Alpine 3.15

| 数据库 | 版本 | 标签示例 | 状态 | 更新时间 |
|--------|------|----------|------|----------|
| MariaDB | 10.6.14 | `tekintian/mariadb:10.6.14-alpine3.15` | ⚠️ 维护 | 2026-04-23 |


### Alpine 3.16

| 数据库 | 版本 | 标签示例 | 状态 | 更新时间 |
|--------|------|----------|------|----------|
| MariaDB | 10.6.16 | `tekintian/mariadb:10.6.16-alpine3.16` | ⚠️ 维护 | 2026-04-23 |


### Alpine 3.17

| 数据库 | 版本 | 标签示例 | 状态 | 更新时间 |
|--------|------|----------|------|----------|
| MariaDB | 10.6.16 | `tekintian/mariadb:10.6.16-alpine3.17` | ⚠️ 维护 | 2026-04-23 |


### Alpine 3.18

| 数据库 | 版本 | 标签示例 | 状态 | 更新时间 |
|--------|------|----------|------|----------|
| MariaDB | 10.11.11 | `tekintian/mariadb:10.11.11-alpine3.18` | ⚠️ 维护 | 2026-04-23 |


### Alpine 3.19

| 数据库 | 版本 | 标签示例 | 状态 | 更新时间 |
|--------|------|----------|------|----------|
| MariaDB | 10.11.14 | `tekintian/mariadb:10.11.14-alpine3.19` | ✅ 稳定 | 2026-04-23 |


### Alpine 3.20

| 数据库 | 版本 | 标签示例 | 状态 | 更新时间 |
|--------|------|----------|------|----------|
| MariaDB | 10.11.16 | `tekintian/mariadb:10.11.16-alpine3.20` | ✅ 推荐 | 2026-04-23 |


### Alpine 3.21

| 数据库 | 版本 | 标签示例 | 状态 | 更新时间 |
|--------|------|----------|------|----------|
| MariaDB | 11.4.10 | `tekintian/mariadb:11.4.10-alpine3.21` | 🆕 最新 | 2026-04-23 |


### Alpine 3.22

| 数据库 | 版本 | 标签示例 | 状态 | 更新时间 |
|--------|------|----------|------|----------|
| MariaDB | 11.4.10 | `tekintian/mariadb:11.4.10-alpine3.22` | ⚠️ 维护 | 2026-04-23 |


### Alpine 3.23

| 数据库 | 版本 | 标签示例 | 状态 | 更新时间 |
|--------|------|----------|------|----------|
| MariaDB | 11.4.10 | `tekintian/mariadb:11.4.10-alpine3.23` | ⚠️ 维护 | 2026-04-23 |


---

## 标签规范

### 完整标签
```
tekintian/mariadb:<mariadb_version>-alpine<alpine_version>
```

**示例**:
```bash
tekintian/mariadb:10.11.16-alpine3.20
tekintian/mariadb:11.4.10-alpine3.21
```

### 简写标签（最新 Alpine）
```
tekintian/mariadb:<mariadb_version>
```

**示例**:
```bash
tekintian/mariadb:10.11.16    # 等同于 10.11.16-alpine3.20
```

### latest 标签
```
tekintian/mariadb:latest   # 指向最新 LTS 版本
```

---

## 版本选择建议

### 生产环境
- ✅ **推荐**: MariaDB 10.11 (LTS)
- ✅ **可选**: MariaDB 10.6 (LTS)

### 开发环境
- ✅ **推荐**: MariaDB 11.x (最新特性)
- ✅ **可选**: MariaDB 10.11

### 迁移场景
- MySQL 5.7 → MariaDB 10.6/10.11 (最佳兼容)
- MySQL 8.0 → MariaDB 10.6+ (需注意认证插件)

---

## 构建命令示例

```bash
# 构建 MariaDB（版本由 Alpine 决定）
./build.sh 3.20
./build.sh 3.21
./build.sh 3.19
```

---

## 更新日志

### ${GENERATED_DATE}
- ✅ 自动更新版本对应表
- ✅ 从 Alpine 官方仓库获取最新版本
- ✅ 移除 MySQL 相关逻辑（Alpine 中只有 mariadb 包）

---

## 参考资源

- [MariaDB 版本生命周期](https://mariadb.com/kb/en/release-policy/)
- [Alpine Linux 版本](https://alpinelinux.org/releases/)
- [Alpine Packages](https://pkgs.alpinelinux.org/packages)
