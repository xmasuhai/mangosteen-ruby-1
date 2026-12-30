# Law of Demeter 重构提示词

> **适用场景**：控制器/服务层出现深层链式调用（`a.b.c.d`），需封装为语义化方法降低耦合
> **参考文档**：`app/controllers/api/v1/items_controller.rb`（Git commit: `6b04168`）
> **重构类型**：Delegate 模式 / 封装私有方法

---

## 🎯 重构目标

将违反 Law of Demeter 的深层链式调用，重构为单一语义化委托方法。

---

## 📍 问题代码定位

**文件**：`app/controllers/api/v1/items_controller.rb`  
**行号**：第 44 行（重构前）  
**Git 版本**：`6b04168225165a3bacd1c7f054011fc9959d2848`

```ruby
# ❌ 重构前：违反 Demeter 定律（4 层链式调用）
return render json: { errors: e.record.errors.full_messages },
  status: :forbidden unless tags_id & all_user_tag_ids == tags_id
```

---

## ⚠️ 重构原因与依据

| 维度 | 说明 |
|------|------|
| **耦合问题** | 控制器直接依赖 `ActiveRecord::RecordInvalid` → `record` → `errors` → `full_messages` 完整内部结构 |
| **脆弱性** | Rails 任意层 API 变更（如 `errors` 接口调整）均会导致控制器崩溃 |
| **测试困难** | 单测需构造完整异常对象链，无法轻易 stub 单层 |
| **作用域 Bug** | 原代码第 46 行误用 `item.errors`（`item` 在 rescue 块不可用），应为 `e.record.errors` |
| **单一职责** | 控制器不应知晓“错误消息如何生成”，只需“需要什么错误消息” |

**依据原则**：
- **Law of Demeter（最少知识原则）**：对象只应与直接朋友交谈，不调用“朋友的朋友”
- **Rails 最佳实践**：控制器薄化，业务逻辑/数据访问下沉至模型或私有方法

---

## ✅ 重构方案

### 1. 替换调用链为委托方法

```ruby
# ✅ 重构后：仅依赖 1 个自定义私有方法
return render json: { errors: record_errors_full_messages(e.record) },
  status: :forbidden unless tags_id & all_user_tag_ids == tags_id
```

### 2. 新增私有封装方法（置于 `private` 之后）

```ruby
private

# Encapsulate the Law of Demeter chain: exception -> record -> errors -> full_messages
def record_errors_full_messages(record)
  record.errors.full_messages
end
```

### 3. 同步修复作用域 Bug

```ruby
# 第 46 行：item.errors → e.record.errors
render json: { errors: e.record.errors }, status: :unprocessable_content
```

---

## 📋 通用重构检查清单

| 检查项 | 通过标准 |
|--------|----------|
| 链式调用深度 | 原 `≥3` 层 → 重构后 `1` 层 |
| 方法可见性 | 委托方法置于 `private` |
| 返回值一致性 | 与原链完全一致（`Array<String>`） |
| 语义化命名 | 方法名表达“业务意图”而非实现细节 |
| 同类调用复用 | 全项目同模式调用统一提取 |
| 测试验证 | 可直接 stub 委托方法，无需构造深层对象 |

---

## 🔄 同类场景速查表

| 场景 | 违反示例 | 重构模式 |
|------|----------|----------|
| 模型关联链 | `user.profile.address.city` | `delegate :city, to: :address, prefix: true` |
| 外部 API 调用 | `GitHubClient.new.repos(handle).commits.last.sha` | 服务对象封装 `latest_commit_sha(handle)` |
| 序列化/视图 | `json.name order.user.profile.full_name` | 模型增 `customer_name` 方法 |
| 授权策略 | `policy.record.user.id == current_user.id` | 策略增 `owned_by?(user)` 方法 |
| **异常错误消息** | `e.record.errors.full_messages` | **私有委托 `record_errors_full_messages(record)`** |

---

## 🏷️ 标签

`#law-of-demeter` `#delegate-pattern` `#controller-refactoring` `#rails-best-practices` `#coupling-reduction`

---

## 📝 使用示例

```bash
# 在新文件中应用此模式时，复制以下模板：

# 1. 识别违反点：寻找 a.b.c.d 形式的链式调用
# 2. 创建私有方法封装最内层语义
# 3. 替换调用点
# 4. 运行测试验证行为不变
# 5. 提交时引用此 prompt 及 git 版本号
```

---

> **生成时间**：2026-12-30  
> **源提交**：`6b04168225165a3bacd1c7f054011fc9959d2848`  
> **关联文件**：`app/controllers/api/v1/items_controller.rb`