# lisi Docs Map

This directory contains the public documentation shipped with `lisi`.

Chinese documents are the primary source. English content is provided in separate `*-EN.MD` files.

## Recommended Reading Order

1. `../../README.md`
2. `lisi-interface-change-guide.md`
3. `lisi-transport-contract.md`
4. `lisi-io-provider-contract.md`
5. `lisi-runtime-example.md`

For English readers:

- `../../README-EN.MD`
- `README-EN.MD`
- `lisi-interface-change-guide-EN.MD`
- `lisi-transport-contract-EN.MD`
- `lisi-io-provider-contract-EN.MD`
- `lisi-runtime-example-EN.MD`

## Public Documentation Layers

### Project definition

- `../../README.md`

### Interface and integration guidance

- `lisi-interface-change-guide.md`
- `lisi-transport-contract.md`
- `lisi-io-provider-contract.md`
- `lisi-runtime-example.md`

## Review Rules

- Keep the root package small and stable.
- Prefer richer capability in subpackages such as `lisi.net` and `lisi.runtime`.
- Treat host, device, and network output as best-effort runtime data rather than identity guarantees.
- Keep README, `src/lib.cj`, and public docs aligned.
