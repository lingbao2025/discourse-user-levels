# discourse-user-levels

给 Discourse 增加基于经验的用户等级与头衔系统。经验值来自官方插件 `discourse-gamification`（作为账本与计分引擎），等级插件只负责等级规则、幂等发放封装、展示与后台管理。

当前版本 **0.3.2**，作者 **灵宝仙君**。

- 等级 **不等于用户组**，不改变任何权限；
- 经验 **不可消费、不可兑换**，与签到插件里可消费的积分完全独立记账；
- 等级 **只升不降**：`user_level_states` 记录历史最高等级，经验回落不降级。

## 功能

- **后台等级配置**：`/admin/plugins/discourse-user-levels/user-levels-manage`（旧地址 `/admin/plugins/discourse-user-levels/manage` 后端仍兼容），可新增/编辑/删除/上下移动等级，字段：等级号、头衔、所需经验、颜色、图标、说明、启用。
- **后台管理页路由**：子路由 path 必须全局唯一（`user-levels-manage`）。曾在 2026-12-18 与签到插件同用 `manage` 导致两插件路由冲突、签到后台页崩溃，详见下方修复记录。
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
| 上传自定义图标总提示「图标上传失败」（实际后端已成功） | `/uploads.json` 返回平铺的上传对象 `{id,url,...}`，前端却读 `response.upload.id` | 改为 `response?.upload || response`，兼容两种结构（v0.3.2） |
| 用户卡片上等级徽章罩住「领导者」头衔 | 核心 `user-card.scss` 的 `.first-row .names span { display:block }` 命中徽章内元素；徽章容器又误用带 `ellipsis/overflow:hidden` 的 `names__secondary` 类 | 徽章容器去掉 `names__secondary`，pill 由 `<span>` 改 `<div>`；`user-levels.scss` 的 `.ul-card-badge` 规则隔离，徽章独立成行、头衔完整显示 |
| rebuild 升级内核后全站白屏（签到插件 initializer 调已删除的 `api.addUserNavSidebarLink`） | 新版内核移除旧 API，插件 initializer 无条件调用导致 Ember 启动中断 | 两个插件所有 initializer 的插件 API 调用加 `hasApi()` / `typeof api.xxx === "function"` 守卫；本插件 `setAdminPluginIcon`、`addAdminPluginConfigurationNav` 同样加守卫 |
| 后台签到管理页报「出了点问题」`There is no route named adminPlugins.show.checkin-rewards-manage` | 本插件与签到插件都在 `adminPlugins.show` 下注册子路径 `manage`，路由冲突后签到路由被丢弃 | 本插件子路由 path 改为 `user-levels-manage`，签到改为 `checkin-rewards-manage`；后端 scope 各补对应 `get` 路由，旧 `/manage` 保留兼容 |
| 后台管理页 / 前台样式异常排查结论 | 新内核下需用 `import { i18n } from "discourse-i18n"`；改 `.gjs`/`.scss`/语言包后必须重新预编译并重启容器 | — |

> 运维经验：改插件源码后必须同步两处——宿主 `/var/discourse/shared/standalone/plugins-src/discourse-user-levels`（持久副本，供下次 rebuild）与容器 `/var/www/discourse/plugins/discourse-user-levels`（当前运行副本），属主 `discourse:discourse`；改动含 `.gjs`/`.scss`/语言包时需在容器内以 discourse 用户重新 `bundle exec rake assets:precompile` 并重启容器。client 端语言包改动必须重启进程才生效（运行时内存缓存）。
>
> **插件目录需保留独立 `.git` 仓库**（remote 指向 `git.hanfuit.com/hanfuit/…`，非 discourse 组织）：后台插件列表的「作者」与 commit 号由仓库信息得出。目录若没有 `.git`，Discourse 的 GitRepo 会向上找到核心仓库 `/var/www/discourse/.git`，被判定为 Discourse 官方插件，页面就会显示「作者 Discourse」并带出内核 commit。更新源码后在 plugins-src 目录执行 `git add -A && git commit`，并把 `.git` 一并同步进容器。

## 目录结构（主要文件）

```
plugin.rb                      # 插件入口：路由、迁移挂载、require、序列化器扩展
config/settings.yml            # 站点设置定义
config/locales/                # server.*.yml + client.*.yml
app/controllers/.../           # user_levels_controller（用户端）+ admin_controller（后台 API）
app/models/.../                # 等级、用户状态、发放审计模型
lib/discourse_user_levels/     # 服务层（等级计算、经验发放等）
db/migrate/                    # 建表迁移 + 20261218000001_add_icon_upload_to_user_levels
assets/javascripts/discourse/
  components/user-level-badge.gjs        # 帖子/卡片等级徽章
  controllers/user-levels.js / routes / templates（等级中心页）
  initializers/                          # 侧边栏入口、导航
admin/assets/javascripts/discourse/      # 后台等级管理页（路由/控制器/模板）
```


## 回滚

- 关闭 `user_levels_enabled` 立即隐藏入口与徽章；
- 关闭 `discourse_gamification_enabled` 停止经验计分；
- 代码回滚：从 `app.yml` 移除新插件复制钩子并还原 `checkin_service.rb`，重新 rebuild；插件表保留不影响论坛。
