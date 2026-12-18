# discourse-user-levels

给 Discourse 增加基于经验的用户等级与头衔系统。经验值来自官方插件 `discourse-gamification`（作为账本与计分引擎），等级插件只负责等级规则、幂等发放封装、展示与后台管理。

- 等级 **不等于用户组**，不改变任何权限；
- 经验 **不可消费、不可兑换**，与签到插件里可消费的积分完全独立记账；
- 等级 **只升不降**：`user_level_states` 记录历史最高等级，经验回落不降级。

## 功能

- **后台等级配置**：`/admin/plugins/discourse-user-levels`，可新增/编辑/删除/上下移动等级，字段：等级号、头衔、所需经验、颜色、图标、说明、启用。
- **自定义等级图标**：图标列支持内置 Font Awesome 图标，也可上传 PNG / JPG / WebP / SVG（≤512KB，`upload_type=user_level_icon`）；上传后写入 `user_levels.icon_upload_id`，展示时优先用图片，点「恢复内置图标」可回退。
- **校验**：至少 1 个启用等级；第 1 级所需经验必须为 0；启用等级所需经验严格递增；等级号唯一。
- **默认 6 级种子**：新手上路 0 / 初出茅庐 200 / 小有名气 1500 / 论坛常客 4500 / 资深达人 10800 / 传奇元老 28800。
- **经验来源**：
  - 每日签到（监听签到插件事件 `checkin_rewards_checked_in`）；
  - 发帖 / 回帖 / 获赞 / 被采纳 / 每日访问等（gamification 自动计分，插件内配置分值）；
  - 管理员手动加经验（后台 → 手动加经验）。
- **匹配 / 补签经验**：补签也会触发同一事件，按被补那一天的固定签到经验发放；幂等键为 `checkin:#{user_id}:#{date}`，同一天只记一次。
- **等级中心** `/user-levels`（登录可见，侧边栏注册入口）：当前等级徽章、头衔、总经验、距下一级进度条、全部等级表、经验记录。
- **前台展示**：帖子作者用户名旁显示 `LVx · 头衔` 徽章；用户卡片（`user-card-after-username` outlet）与个人主页显示等级徽章，用户与卡片序列化器都带 `user_level`。
- **等级只升不降**：`user_level_states.highest_level` 记录历史最高等级。
- **经验刷新**：写入 `gamification_score_events` 后入队 `Jobs::RefreshUserLevelScores`，按用户 10 秒防抖，当级重算并刷新物化视图；失败由 gamification 每小时定时任务兜底。

## 数据表

| 表 | 说明 |
| --- | --- |
| `user_levels` | 等级配置：`level`(唯一)、`title`、`min_exp`、`color`、`icon`(内置图标名)、`icon_upload_id`(自定义图标，指向 `Upload`)、`description`、`enabled` |
| `user_level_states` | 用户等级状态：`user_id`(唯一)、`highest_level`、`highest_level_id` |
| `user_level_awards` | 经验发放幂等与审计：`(user_id, reference)` 唯一、`source`、`points`、`description`、`gamification_score_event_id`、`granted_by_id` |

## 接口

用户端（需登录）：

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/user-levels/api/summary` | 当前用户等级概览：`enabled`、`exp_total`、`current_level`、`next_level`、`progress`、`max_level`、`levels`、`recent_awards`；等级对象含 `icon_url`（自定义图标）|

后台（仅管理员）：

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/admin/plugins/discourse-user-levels/data` | 等级列表、设置值、统计 |
| POST | `/admin/plugins/discourse-user-levels/levels` | 新增等级 |
| PUT | `/admin/plugins/discourse-user-levels/levels/:id` | 修改等级；传 `icon_upload_id` 设置自定义图标，传空字符串恢复内置图标 |
| DELETE | `/admin/plugins/discourse-user-levels/levels/:id` | 删除等级 |
| POST | `/admin/plugins/discourse-user-levels/levels/:id/move` | 上移/下移（`direction=up/down`） |
| POST | `/admin/plugins/discourse-user-levels/award` | 手动加经验：`username`、`points`、`note` |

## 设置项

后台 **设置 → 插件 → user_levels**：

| 设置项 | 默认值 | 说明 |
| --- | --- | --- |
| `user_levels_enabled` | `true` | 总开关（前台入口、徽章、等级页） |
| `user_levels_checkin_exp` | `5` | 每日签到（含补签）获得的经验，0 表示不加 |
| `user_levels_display_in_posts` | `true` | 是否在帖子作者处显示等级徽章 |

> 经验计算依赖 `discourse_gamification_enabled`；gamification 未启用时等级插件所有读取/写入都安全返回 0 / 不发放，不影响签到与论坛访问。

## 签到插件联动

`discourse-checkin-rewards` 在每日签到和补签事务提交后触发：

```ruby
DiscourseEvent.trigger(
  :checkin_rewards_checked_in,
  user: locked_user,
  checkin: checkin,
  date: date,
  source: "checkin", # 或 "makeup"
)
```

两个插件互不 require、互不调用内部常量；只装签到不装等级时事件无人监听也不影响签到。

## 部署

标准 Docker 安装，源码位于 `/var/discourse/shared/standalone/plugins-src/discourse-user-levels`，由 `containers/app.yml` 的 `hooks.after_code` 复制进镜像，改后 `cd /var/discourse && ./launcher rebuild app`。

## 2026-12-18 修复记录

| 现象 | 原因 | 修复 |
| --- | --- | --- |
| `/user-levels` 侧边栏入口重复、只有最后一个能点 | `customSectionLinks` 是模块级数组、跨启动不清空，初始化器每次启动都追加一次 | 初始化器先检查同名链接是否已存在，已存在则跳过 |
| 「全部等级」卡片空白 | GJS 严格模板下 `{{@controller.isCurrent level.id}}` 在模板里调用 controller 方法会直接抛错，整个 `#each` 不渲染 | controller 全部改成 getter，`levels` 每项预置 `isCurrent` / `isReached` / `color` / `icon`，模板只读属性 |
| 等级圆点透明 | `.ul-level-dot` 没有背景色 | 模板内联 `background: level.color`，CSS 加兜底色 |
| 进度条永远 0 宽 | `.ul-progress-fill` 没有宽度 | 模板内联 `width: progressPercent%` |
| 经验记录标签可能报错 | `awardLabel()` 用全局 `I18n.t` 但未 import | 改为 `import { i18n } from "discourse-i18n"`，并预置每项 `label` |
| 后台所有按钮报错 | `user-levels-manage.js` 大量 `I18n.t` 未 import | 补 import 并替换为 `i18n(...)` |
| 用户卡片没有等级徽章 | `add_to_serializer(:user, ...)` 覆盖不到 `UserCardSerializer`（`/u/:username/card.json`） | 额外 `add_to_serializer(:user_card, :user_level)`，并用 `renderInOutlet("user-card-after-username")` 渲染徽章组件 |
| 自定义图标会被转 JPEG / 被孤儿清理删掉 | `UploadCreator::ADMIN_ASSET_TYPES` 不含新上传类型；`user_levels` 的引用不算「被使用」 | 把 `user_level_icon` 加入该常量白名单，并注册 `Upload.add_in_use_callback` |

## 回滚

- 关闭 `user_levels_enabled` 立即隐藏入口与徽章；
- 关闭 `discourse_gamification_enabled` 停止经验计分；
- 代码回滚：从 `app.yml` 移除新插件复制钩子并还原 `checkin_service.rb`，重新 rebuild；插件表保留不影响论坛。
