# lisi 文档索引

这里是 `lisi` 随仓库发布的公开文档目录。

默认以中文文档为主，英文内容单独放在对应的 `*-EN.MD` 文件中。

## 推荐阅读顺序

1. `../../README.md`
2. `lisi-interface-change-guide.md`
3. `lisi-transport-contract.md`
4. `lisi-io-provider-contract.md`
5. `lisi-runtime-example.md`

如果需要英文版，可查看：

- `../../README-EN.MD`
- `README-EN.MD`
- `lisi-interface-change-guide-EN.MD`
- `lisi-transport-contract-EN.MD`
- `lisi-io-provider-contract-EN.MD`
- `lisi-runtime-example-EN.MD`

## 当前公开文档分层

### 项目定义

- `../../README.md`

### 接口与集成说明

- `lisi-interface-change-guide.md`
- `lisi-transport-contract.md`
- `lisi-io-provider-contract.md`
- `lisi-runtime-example.md`

## 审阅规则

- 根包保持小而稳定。
- 更丰富的能力优先放在 `lisi.net` 与 `lisi.runtime` 这类子包。
- 主机、设备、网络输出都属于 best-effort 的运行态信息，不应被当作稳定身份承诺。
- README、`src/lib.cj` 与公开文档要始终保持一致。
