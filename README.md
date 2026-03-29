# Reminder

Reminder 是一个 Apple Watch 定时提醒器 MVP。  
当前版本聚焦在“定时单元 + 固定间隔提醒 + 本地通知调度”这条核心链路，并为后续扩展到 `iPhone + Watch 协同` 预留了架构空间。

## 产品目标

用户可以在 Apple Watch 上创建多个定时单元。  
每个定时单元代表一组独立的提醒规则，应用会在满足规则的时间点触发提醒通知。

适用场景包括：

- 喝水提醒
- 站立提醒
- 休息提醒
- 专注间歇提醒

## MVP 需求范围

当前 MVP 明确包含以下能力：

- 创建、编辑、启用、停用、删除定时单元
- 日期范围生效
- 星期循环生效
- 一天内固定开始时间、结束时间
- 分钟级固定提醒间隔
- Apple Watch 本地通知提醒
- 最近提醒记录
- 应用内提醒历史清理

当前 MVP 明确不包含：

- 跨天时间段
- 复杂规则组合
- 云同步
- 多设备同步
- 智能提醒
- 与健康、日历等系统深度联动

## 产品约束

- 不支持跨天
  例如 `22:00 - 02:00` 不支持
- 不支持复杂规则
  仅支持“日期范围 + 星期 + 日内时间段 + 固定间隔”
- 定时单元数量有限制
  当前版本最多支持 `12` 个定时单元
- App 内会以小字提示该上限

## 核心概念

### 定时单元

每个定时单元包含：

- 名称
- 启用状态
- 生效开始日期
- 生效结束日期，可为空
- 生效星期集合
- 每日开始时间
- 每日结束时间
- 间隔分钟数
- 提醒样式
- 通知标题
- 通知正文
- 自动清理开关
- 自动清理延迟时间

### 提醒规则

一个定时单元的触发条件由四部分组成：

- 是否启用
- 日期范围是否命中
- 星期是否命中
- 当前时间是否命中“开始时间到结束时间之间的固定间隔点”

## 当前技术方案

技术栈：

- `SwiftUI`
- `SwiftData`
- `UserNotifications`

当前采用的是 `纯 Apple Watch 本地调度` 方案：

- 数据保存在 Watch 本地
- 应用自己计算未来提醒点
- 应用把提醒点注册成本地通知
- 启动时与回到前台时自动重排未来提醒

## 整体架构

项目按四层拆分：

- `UI 层`
  Watch 界面、列表、详情、编辑、最近提醒
- `Domain 层`
  定时规则、命中判断、occurrence 计算
- `Service 层`
  通知调度、权限、历史清理
- `Persistence 层`
  SwiftData 持久化

### 主要模块

#### `TimerUnit`

业务核心模型，描述一个定时单元的全部配置。

#### `OccurrenceCalculator`

纯规则计算模块。  
输入定时单元和时间窗口，输出未来命中的提醒时间点。

#### `WatchNotificationScheduler`

负责：

- 请求通知权限
- 清理旧通知
- 计算未来提醒点
- 注册本地通知
- 合并同一时刻的多个提醒
- 控制最大待注册通知数

#### `ReminderHistoryStore`

负责：

- 保存已调度/历史提醒记录
- 清理过期记录
- 为“最近提醒”界面提供数据

#### `TimerUnitRepository`

负责定时单元的增删改查与数量上限控制。

## 调度策略

当前采用：

- `24 小时滑动窗口`
- App 启动时刷新调度
- App 回到前台时刷新调度
- 编辑/删除/启停后刷新调度

为降低系统通知队列超限风险，当前还增加了：

- 同一时刻多个提醒合并成一条通知
- 待注册通知数量上限控制

## 为未来 iPhone 协同预留的扩展点

当前架构没有把规则写死在 Watch UI 中，后续可以较平滑地演进为 `iPhone + Watch 协同`：

- `TimerUnit` 模型可复用
- `OccurrenceCalculator` 可复用
- `Scheduler` 可切换责任归属
- `Repository` 可从本地仓库升级为“本地 + 同步”

未来扩展方向：

- iPhone 端负责更完整的编辑体验
- iPhone 端负责主调度
- Watch 端负责展示、快速控制和兜底

## 当前目录结构

- `WatchTimer.xcodeproj/`
  Xcode 工程
- `WatchTimerWatchApp/`
  Apple Watch App 源码
- `WatchTimerTests/`
  测试骨架
- `docs/`
  架构说明、验证清单等文档
- `TEST-CASES.md`
  当前测试用例与通过状态

## 当前状态说明

当前项目已经可以：

- 构建 watchOS Simulator 版本
- 安装到 Apple Watch 模拟器
- 启动运行
- 创建和编辑定时单元
- 发送快速测试提醒
- 构建 iPhone 版本
- 安装到 iPhone 模拟器
- 作为 companion 包把 Watch App 嵌入 iPhone App
- 在 iPhone 与 Watch 端显示同步状态

## 当前收口清单

### 已成立

- `TimerUnit`、`OccurrenceCalculator`、SwiftData 持久化等核心业务逻辑已经成型
- Watch 端本地提醒与快速测试提醒链路可运行
- iPhone 端列表、编辑、新建等主流程已成型
- iPhone target 与 Watch target 都可以单独构建、安装、启动
- iPhone 包内已经包含 `Watch/Reminder.app`
- 双端同步状态提示与诊断信息已经接入界面和本地偏好设置
- iPhone 端图标资源已经补齐

### 仍需收口

- 真机/标准 Xcode 运行链下的 companion 安装关系
- `WatchConnectivity` 在 companion 正常安装后的端到端同步验证
- Watch 端定时提醒在真实设备上的稳定性回归
- iPhone 端是否需要承担通知调度职责的产品决策
- iPad 图标尺寸还有告警，需要再补 1x 资源以消除构建警告

### 当前阻塞

- `simctl` 方式安装到模拟器时，系统仍未把当前双端实例识别成可通信的 companion 对
- 当前诊断结果为：
  - iPhone 端：`同步失败`，详情 `Watch app is not installed.`
  - Watch 端：`未连接到 iPhone`，详情 `请先打开手机端 Reminder`
- 这说明当前主要阻塞已不在业务逻辑，而在 companion 安装链和系统识别关系

### 下一步建议

- 用 Xcode 直接选择真实 `iPhone + Apple Watch` 或配对模拟器运行 `ReminderiOS`
- 优先验证系统是否会自动安装 companion Watch App
- companion 安装链确认无误后，再回归双端数据同步
- 同步验证通过后，再回到提醒稳定性与产品体验打磨

## 相关文档

- [MVP Architecture](/Users/zxu/Projects/WatchTimer/docs/MVP-Architecture.md)
- [Validation Checklist](/Users/zxu/Projects/WatchTimer/docs/Validation-Checklist.md)
- [Test Cases](/Users/zxu/Projects/WatchTimer/TEST-CASES.md)
