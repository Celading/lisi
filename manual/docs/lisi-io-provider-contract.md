# lisi IO provider 合同

`lisi.io` v1 冻结 provider 选择、stream progress、bounded buffering、
backpressure、lifecycle 与错误映射语义。它不实现 HTTP，也不承诺任何
native backend 已达到生产级。

## Provider registry

内置 registry 只有两条声明：

- `std-fs-blocking`
  - 唯一稳定默认；
  - aliases：`std-fs`、`blocking`、`default`；
  - 声明 `READ / WRITE / FLUSH / CLOSE`；
  - 默认 buffer 上限 `64 KiB`。
- `native-platform-experimental`
  - aliases：`native`、`platform-native`；
  - 必须 `allowExperimental = true`；
  - 即使被显式选中，`selectionClass` 仍是
    `EXPERIMENTAL_NOT_PRODUCTION_VERIFIED`；
  - 真实平台实现和 production promotion 不属于 v1 合同证明。

Registry 必须满足：provider id 与 alias 唯一、恰好一个稳定默认、默认
provider 必须是 `std-fs-blocking` 且状态为 `STABLE`、buffer limit 为正数。

## Selection policy

`IoPolicy` 表达 preferred provider、实验能力开关、required operations 与
调用方 buffer 上限。`maxBufferedBytes = 0` 表示采用 provider 默认值，负数
会以无效策略拒绝。选择顺序是：

1. 已解析的 preferred provider；
2. 稳定默认；
3. 其他候选。

Unavailable、未 opt-in 的 experimental provider，以及缺少 required
operation 的候选都会进入 `blockedCandidates`。实验 provider 的 fallback
chain 必须指向稳定默认。

## Stream progress

- `Progress` 必须携带大于零且不超过请求量的字节数；
- `NoProgress` 必须是零字节，并进入有上限的 no-progress guard；
- read `Eof` 必须是独立的零字节 turn，final bytes 先作为 `Progress` 返回；
- write 不允许返回 `Eof`；
- 零字节不能被标记为成功 progress。

`IoNoProgressGuard` 在连续 no-progress 次数超过 budget 后返回
`NO_PROGRESS_LIMIT_EXCEEDED`；任意 progress 或 EOF 会重置计数。

## Buffering 与 backpressure

`IoBufferPolicy` 固定三个边界：

- `maxBufferedBytes`
- `highWatermarkBytes`
- `lowWatermarkBytes`

达到 high watermark 后 producer 必须暂停。暂停后只有下降到 low
watermark 或以下才恢复；达到 max 则进入 `SATURATED`。任何 incoming
bytes 使总量超过 max 都返回 `BUFFER_LIMIT_EXCEEDED`。

## Cancellation、timeout 与错误

- cancellation 与 timeout 同时可见时，cancellation 优先；
- timeout 映射为可由上层重新决策的 typed failure，不等于自动 retry；
- closed、unsupported 与未知 backend failure 保持不同错误种类；
- `FLUSH` unsupported 必须显式返回，不能假装成功。

## Lifecycle

`IoCloseSemantics` 区分 caller-owned 与 adapter-owned 两种幂等所有权。
`IoCloseGuard.close()` 首次返回 `CLOSED_NOW`，后续返回
`ALREADY_CLOSED`，从合同层阻止 double-close 被误当成第二次资源释放。
shared-reference 生命周期不在 v1 承诺内，后续必须有真实 refcount 行为后
才能加入合同。

## 当前非承诺

- 没有 native provider runtime；
- 没有零拷贝或性能结论；
- 没有默认翻转；
- 没有证明任何消费方已接入真实 stream/sink；
- 真实 transport acceptance 需要由消费方在独立适配与行为测试中完成。
